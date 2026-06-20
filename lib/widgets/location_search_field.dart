import 'dart:async';
import 'package:flutter/material.dart';
import 'package:copilot/models/place_suggestion.dart';
import 'package:copilot/services/location_service.dart';

typedef PlaceSelected = void Function(PlaceSuggestion place);

class LocationSearchField extends StatefulWidget {
  final TextEditingController controller;
  final String hintText;
  final IconData icon;
  final PlaceSelected onSelected;
  final EdgeInsetsGeometry contentPadding;

  const LocationSearchField({
    super.key,
    required this.controller,
    required this.hintText,
    required this.icon,
    required this.onSelected,
    this.contentPadding = const EdgeInsets.symmetric(
      horizontal: 16,
      vertical: 14,
    ),
  });

  @override
  State<LocationSearchField> createState() => _LocationSearchFieldState();
}

class _LocationSearchFieldState extends State<LocationSearchField> {
  final _focusNode = FocusNode();
  final _layerLink = LayerLink();
  final _service = LocationService();
  OverlayEntry? _overlayEntry;
  List<PlaceSuggestion> _suggestions = [];
  Timer? _debounce;
  bool _loading = false;
  final GlobalKey _fieldKey = GlobalKey();
  bool _isOverlayVisible = false;
  String _lastQuery = '';

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    _removeOverlay();
    _debounce?.cancel();
    _focusNode.dispose();
    widget.controller.removeListener(_onChanged);
    super.dispose();
  }

  void _onFocusChange() {
    if (!_focusNode.hasFocus) {
      // Delay removal to allow tap events to process
      Future.delayed(const Duration(milliseconds: 200), () {
        if (!_focusNode.hasFocus && mounted) {
          _removeOverlay();
        }
      });
    } else if (widget.controller.text.isNotEmpty && _suggestions.isEmpty) {
      _fetchSuggestions(widget.controller.text);
    }
  }

  void _onChanged() {
    final query = widget.controller.text.trim();

    // Prevent unnecessary API calls if query hasn't changed
    if (query == _lastQuery) return;
    _lastQuery = query;

    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      final currentQuery = widget.controller.text.trim();
      if (currentQuery != query) return; // Query changed during debounce

      if (currentQuery.isNotEmpty && _focusNode.hasFocus) {
        _fetchSuggestions(currentQuery);
      } else {
        setState(() {
          _suggestions = [];
        });
        _removeOverlay();
      }
    });
  }

  Future<void> _fetchSuggestions(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _suggestions = [];
        _loading = false;
      });
      _removeOverlay();
      return;
    }

    try {
      if (mounted) {
        setState(() => _loading = true);
      }
      final results = await _service.searchPlaces(query);
      if (!mounted) return;

      // Only update if query hasn't changed during fetch
      if (widget.controller.text.trim() == query) {
        setState(() {
          _suggestions = results;
          _loading = false;
        });
        _showOverlay();
      }
    } catch (e) {
      // On any failure, show no results to avoid UI freeze
      if (mounted) {
        setState(() {
          _suggestions = [];
          _loading = false;
        });
        _removeOverlay();
      }
    }
  }

  void _showOverlay() {
    if (!mounted || !_focusNode.hasFocus) return;

    if (_suggestions.isEmpty && !_loading) {
      _removeOverlay();
      return;
    }

    if (_overlayEntry == null) {
      _overlayEntry = OverlayEntry(
        builder: (context) => _buildOverlay(),
        maintainState: true,
      );
      Overlay.of(context, debugRequiredFor: widget).insert(_overlayEntry!);
      _isOverlayVisible = true;
    } else {
      _overlayEntry!.markNeedsBuild();
    }
  }

  void _removeOverlay() {
    if (_isOverlayVisible && _overlayEntry != null) {
      _overlayEntry?.remove();
      _overlayEntry = null;
      _isOverlayVisible = false;
    }
  }

  Widget _buildOverlay() {
    if (!_isOverlayVisible || _overlayEntry == null) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final box = _fieldKey.currentContext?.findRenderObject() as RenderBox?;
    final size = box?.size;
    final fieldWidth = size?.width ?? 300;
    final fieldHeight = size?.height ?? 56;

    // Only render the suggestions panel itself in the overlay so it doesn't block the whole screen.
    return CompositedTransformFollower(
      link: _layerLink,
      showWhenUnlinked: false,
      offset: Offset(0, fieldHeight + 4),
      child: Material(
        elevation: 8,
        borderRadius: BorderRadius.circular(12),
        color: theme.colorScheme.surface,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: 300,
            minWidth: fieldWidth,
            maxWidth: fieldWidth,
          ),
          child: _loading
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                )
              : (_suggestions.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          'No suggestions found',
                          style: TextStyle(
                            color: theme.colorScheme.onSurface.withValues(
                              alpha: 0.6,
                            ),
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: EdgeInsets.zero,
                        shrinkWrap: true,
                        physics: const ClampingScrollPhysics(),
                        itemCount: _suggestions.length,
                        separatorBuilder: (_, __) => Divider(
                          height: 1,
                          color: theme.colorScheme.outline.withValues(
                            alpha: 0.2,
                          ),
                        ),
                        itemBuilder: (context, index) {
                          final s = _suggestions[index];
                          return InkWell(
                            onTap: () {
                              // Prevent multiple taps
                              if (!mounted) return;

                              // Update controller without triggering listener
                              widget.controller.removeListener(_onChanged);
                              widget.controller.text = s.fullAddress;
                              widget.controller.addListener(_onChanged);

                              widget.onSelected(s);
                              _removeOverlay();
                              _focusNode.unfocus();
                            },
                            child: ListTile(
                              dense: true,
                              leading: Icon(
                                Icons.place,
                                color: theme.colorScheme.primary,
                                size: 20,
                              ),
                              title: Text(
                                s.primaryText,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              subtitle: Text(
                                s.fullAddress,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: theme.colorScheme.onSurface.withValues(
                                    alpha: 0.7,
                                  ),
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          );
                        },
                      )),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _layerLink,
      child: TextField(
        key: _fieldKey,
        controller: widget.controller,
        focusNode: _focusNode,
        decoration: InputDecoration(
          hintText: widget.hintText,
          prefixIcon: Icon(
            widget.icon,
            color: Theme.of(context).colorScheme.primary,
          ),
          suffixIcon: widget.controller.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, size: 20),
                  onPressed: () {
                    widget.controller.removeListener(_onChanged);
                    widget.controller.clear();
                    widget.controller.addListener(_onChanged);
                    setState(() {
                      _suggestions = [];
                      _lastQuery = '';
                    });
                    _removeOverlay();
                  },
                )
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: Theme.of(context).colorScheme.surface,
          contentPadding: widget.contentPadding,
        ),
        onTap: () {
          if (widget.controller.text.trim().isNotEmpty &&
              _suggestions.isEmpty) {
            _fetchSuggestions(widget.controller.text.trim());
          } else if (_suggestions.isNotEmpty) {
            _showOverlay();
          }
        },
        onSubmitted: (_) {
          _removeOverlay();
          _focusNode.unfocus();
        },
      ),
    );
  }
}
