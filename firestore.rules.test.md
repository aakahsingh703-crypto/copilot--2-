# Firestore Security Rules Test Documentation

## Overview
This document describes the comprehensive test suite for Firestore security rules. The tests ensure that all access controls, data validation, and edge cases are properly handled.

## Test Setup

### Prerequisites
```bash
npm install --save-dev @firebase/rules-unit-testing
```

### Running Tests

#### Option 1: Using Firebase Emulators
```bash
# Start emulator
firebase emulators:start --only firestore

# In another terminal, run tests
npm test
```

#### Option 2: Using Firebase Emulator Exec
```bash
firebase emulators:exec --only firestore "npm test"
```

## Test Coverage

### 1. Users Collection Tests

#### Read Access
- ✅ Anyone can read user profiles (public access needed for driver info)
- ✅ Users can read their own profile
- ✅ Unauthenticated users can read profiles

#### Create Access
- ✅ Users can create their own profile
- ✅ Users cannot create profile for another user
- ✅ Users must include required fields (id, name, phone)
- ✅ User ID must match document ID

#### Update Access
- ✅ Users can update their own profile
- ✅ Users cannot update another user's profile
- ✅ Users cannot change their user ID
- ✅ Users cannot change critical fields

#### Notifications Subcollection
- ✅ Users can read their own notifications
- ✅ Users cannot read other users' notifications
- ✅ Users cannot create notifications directly (server-side only)
- ✅ Users can update notification read status
- ✅ Users can only update the 'read' field

### 2. Rides Collection Tests

#### Read Access
- ✅ Anyone can read rides (needed for search)
- ✅ Unauthenticated users can read rides
- ✅ Authenticated users can read rides

#### Create Access
- ✅ Authenticated users can create rides
- ✅ Driver ID must match authenticated user
- ✅ All required fields must be present
- ✅ Available seats must be > 0
- ✅ Price per seat must be > 0
- ✅ Users cannot create rides for other drivers

#### Update Access
- ✅ Driver can update their own ride
- ✅ Users cannot update other drivers' rides
- ✅ Driver cannot change driverId
- ✅ Available seats must remain >= 0 if changed
- ✅ Critical fields cannot be modified

#### Activity Logs Subcollection
- ✅ Driver can read activity logs
- ✅ Confirmed passengers can read activity logs
- ✅ Authenticated users can create activity logs
- ✅ Activity logs cannot be updated
- ✅ Activity logs cannot be deleted
- ✅ Activity logs must have required fields

### 3. Bookings Collection Tests

#### Create Access
- ✅ Passengers can create booking requests
- ✅ Users cannot create bookings for other passengers
- ✅ All required fields must be present
- ✅ Status must be 'pending' on creation
- ✅ Seats booked must be > 0
- ✅ Total price must be > 0
- ✅ Passenger ID must match authenticated user

#### Read Access
- ✅ Passenger can read their own booking
- ✅ Driver can read bookings for their ride
- ✅ Other users cannot read bookings
- ✅ Unauthenticated users cannot read bookings

#### Update Access
- ✅ Driver can update booking status
- ✅ Passenger can update their own booking
- ✅ Critical fields cannot be changed (passengerId, driverId, rideId, seatsBooked)
- ✅ Status must be valid ('pending', 'confirmed', 'rejected', 'cancelled')
- ✅ Users cannot change seatsBooked

### 4. Live Locations Collection Tests

#### Create Access
- ✅ Driver can create live location document
- ✅ Passenger cannot create live location document
- ✅ All required fields must be present
- ✅ Driver ID must match authenticated user
- ✅ Ride ID must match document ID
- ✅ Passenger IDs must be a list

#### Read Access
- ✅ Driver can read their own live location
- ✅ Confirmed passengers can read live location
- ✅ Unconfirmed users cannot read live location
- ✅ Unauthenticated users cannot read live location

#### Update Access
- ✅ Driver can update their own live location
- ✅ Passenger cannot update live location
- ✅ Driver cannot change driver_id
- ✅ Driver cannot change ride_id
- ✅ Passenger IDs must remain a list

### 5. Edge Cases

#### Authentication
- ✅ Unauthenticated users cannot create documents
- ✅ Unauthenticated users cannot update documents
- ✅ Unauthenticated users cannot delete documents (except where explicitly allowed)

#### Data Validation
- ✅ Null values are rejected for required fields
- ✅ Invalid data types are rejected
- ✅ Missing required fields are rejected
- ✅ Invalid enum values are rejected

#### Security
- ✅ Users cannot impersonate other users
- ✅ Users cannot modify critical fields
- ✅ Users cannot access data they shouldn't have access to
- ✅ Field-level validation works correctly

## Security Rules Improvements

### Key Improvements Made

1. **Activity Logs Subcollection**: Added rules for `rides/{rideId}/activity_logs/{logId}`
   - Driver and confirmed passengers can read
   - Authenticated users can create (for logging actions)
   - Cannot be updated or deleted (immutable logs)

2. **Enhanced Field Validation**:
   - Required fields validation for all collections
   - Data type validation (int, number, bool, list)
   - Value range validation (seats > 0, price > 0)

3. **Notification Security**:
   - Users cannot create notifications directly
   - Only server-side code should create notifications
   - Users can only update the 'read' field

4. **Booking Security**:
   - Status must be 'pending' on creation
   - Critical fields cannot be changed
   - Status transitions validated

5. **Live Location Security**:
   - Only driver can create/update
   - Passenger IDs must be a list
   - Driver ID and ride ID cannot be changed

6. **Ride Security**:
   - Available seats validation
   - Price validation
   - Driver ID cannot be changed

## Testing Best Practices

1. **Isolation**: Each test is isolated and clears Firestore before running
2. **Coverage**: Tests cover all CRUD operations for each collection
3. **Edge Cases**: Tests include edge cases like null values, invalid types, etc.
4. **Security**: Tests verify that users cannot access/modify data they shouldn't
5. **Validation**: Tests verify that data validation rules work correctly

## Manual Testing Checklist

### Users
- [ ] Create user profile with valid data
- [ ] Try to create profile for another user (should fail)
- [ ] Update own profile
- [ ] Try to update another user's profile (should fail)
- [ ] Read own notifications
- [ ] Try to read another user's notifications (should fail)

### Rides
- [ ] Create ride as driver
- [ ] Try to create ride for another driver (should fail)
- [ ] Update own ride
- [ ] Try to update another driver's ride (should fail)
- [ ] Read any ride (should succeed)
- [ ] Read activity logs for own ride
- [ ] Try to update activity log (should fail)

### Bookings
- [ ] Create booking request as passenger
- [ ] Try to create booking for another passenger (should fail)
- [ ] Driver can update booking status
- [ ] Passenger can update own booking
- [ ] Try to change critical fields (should fail)
- [ ] Read own booking
- [ ] Driver can read bookings for their ride

### Live Locations
- [ ] Driver can create live location
- [ ] Passenger cannot create live location
- [ ] Driver can update live location
- [ ] Passenger cannot update live location
- [ ] Confirmed passenger can read live location
- [ ] Unconfirmed user cannot read live location

## Common Issues and Solutions

### Issue: "Permission denied" when creating notifications
**Solution**: Notifications should be created server-side only. The rules prevent client-side creation for security.

### Issue: "Permission denied" when updating activity logs
**Solution**: Activity logs are immutable. They cannot be updated or deleted to maintain audit trail integrity.

### Issue: "Permission denied" when reading live location
**Solution**: Only the driver and confirmed passengers can read live location. Ensure the user is in the `passenger_ids` array.

### Issue: "Permission denied" when creating booking
**Solution**: Ensure `passengerId` matches the authenticated user's ID and all required fields are present.

## Performance Considerations

1. **Index Requirements**: Some queries may require composite indexes. Check Firestore console for index suggestions.
2. **Query Limits**: List queries should always filter by user ID to avoid reading unnecessary data.
3. **Security Rules Performance**: Rules are evaluated for every read/write. Keep rules efficient and avoid unnecessary `get()` calls.

## Deployment

Before deploying rules to production:

1. ✅ Run all tests locally
2. ✅ Test with Firebase Emulator
3. ✅ Review all security rules
4. ✅ Test edge cases manually
5. ✅ Deploy to staging first
6. ✅ Monitor for permission errors
7. ✅ Deploy to production

## Maintenance

- Review rules quarterly
- Update tests when adding new features
- Monitor Firestore logs for permission errors
- Keep rules documentation up to date

