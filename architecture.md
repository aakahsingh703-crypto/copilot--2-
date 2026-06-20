# CoRoute - Ride Sharing App Architecture

## Overview
CoRoute is a production-ready Flutter ride-sharing application similar to BlaBlaCar, featuring ride posting, searching, booking, and in-app chat functionality.

## Tech Stack
- **Platform**: Flutter (Android, iOS, Web)
- **State Management**: Riverpod
- **Backend**: Firebase (Firestore + Auth)
- **Design**: Custom Material 3 theme with Inter fonts
- **Theme Colors**: Primary Blue (#0A6CF5), Accent Teal (#00C7B7), White

## Project Structure

```
lib/
├── main.dart
├── theme.dart
├── models/
│   ├── user_model.dart
│   ├── ride_model.dart
│   ├── booking_model.dart
│   └── message_model.dart
├── services/
│   ├── auth_service.dart
│   ├── ride_service.dart
│   ├── booking_service.dart
│   └── chat_service.dart
├── providers/
│   ├── auth_provider.dart
│   ├── ride_provider.dart
│   ├── booking_provider.dart
│   └── chat_provider.dart
├── screens/
│   ├── auth/
│   │   ├── login_screen.dart
│   │   └── signup_screen.dart
│   ├── home/
│   │   ├── home_screen.dart
│   │   └── search_results_screen.dart
│   ├── rides/
│   │   ├── post_ride_screen.dart
│   │   └── ride_detail_screen.dart
│   ├── bookings/
│   │   └── bookings_screen.dart
│   ├── profile/
│   │   ├── profile_screen.dart
│   │   └── edit_profile_screen.dart
│   ├── chat/
│   │   └── chat_screen.dart
│   └── main_navigation_screen.dart
└── widgets/
    ├── ride_card.dart
    ├── booking_card.dart
    └── custom_text_field.dart
```

## Data Models

### 1. User Model
- id, email, phone, name, photoUrl
- rating, totalRides
- createdAt, updatedAt

### 2. Ride Model
- id, driverId, driverName, driverPhoto, driverRating
- departureCity, destinationCity
- date, time
- availableSeats, pricePerSeat
- vehicleModel, numberPlate, hasAC
- status (active, cancelled, completed)
- createdAt, updatedAt

### 3. Booking Model
- id, rideId, passengerId, driverId
- passengerName, passengerPhoto, passengerRating
- seatsBooked, totalPrice
- status (pending, confirmed, rejected, completed)
- createdAt, updatedAt

### 4. Message Model
- id, chatId, senderId, receiverId
- text, timestamp
- isRead

## Services Layer

### Auth Service
- signUpWithEmail(email, password)
- signInWithEmail(email, password)
- signOut()
- getCurrentUser()
- updateUserProfile(name, photoUrl)

### Ride Service
- createRide(rideData)
- getRides(filters)
- getRideById(id)
- updateRide(id, data)
- deleteRide(id)
- getDriverRides(driverId)
- searchRides(from, to, date)

### Booking Service
- createBooking(rideId, passengerId, seats)
- getBookingsByPassenger(passengerId)
- getBookingsByDriver(driverId)
- updateBookingStatus(bookingId, status)
- getBookingById(id)

### Chat Service
- sendMessage(chatId, senderId, receiverId, text)
- getMessages(chatId)
- streamMessages(chatId)
- markAsRead(messageId)

## Riverpod Providers

### Auth Provider
- authStateProvider (stream)
- currentUserProvider
- signInProvider
- signUpProvider
- signOutProvider

### Ride Provider
- allRidesProvider
- searchRidesProvider
- driverRidesProvider
- rideDetailProvider

### Booking Provider
- passengerBookingsProvider
- driverBookingsProvider
- createBookingProvider
- updateBookingStatusProvider

### Chat Provider
- messagesProvider
- sendMessageProvider

## Implementation Steps

### Phase 1: Setup & Authentication
1. Update theme.dart with CoRoute colors (#0A6CF5, #00C7B7)
2. Add dependencies (Riverpod, Firebase, intl)
3. Create data models with Firebase serialization
4. Implement Firebase Auth service
5. Create auth providers
6. Build login and signup screens
7. Setup Firebase configuration

### Phase 2: Core Features
8. Implement ride service with Firestore
9. Create ride providers
10. Build home screen with search functionality
11. Build post ride screen
12. Implement search results screen
13. Create ride detail screen

### Phase 3: Booking System
14. Implement booking service
15. Create booking providers
16. Build bookings screen (upcoming/past tabs)
17. Implement booking request flow
18. Add accept/reject booking functionality

### Phase 4: Profile & Chat
19. Build profile screen
20. Implement edit profile functionality
21. Create chat service with Firestore
22. Build chat screen
23. Implement real-time messaging

### Phase 5: Navigation & Polish
24. Create main navigation screen with bottom nav
25. Add custom widgets (ride card, booking card, etc.)
26. Implement filtering options
27. Add error handling and loading states
28. Test all flows

### Phase 6: Testing
29. Run dart analyze
30. Fix any compilation errors
31. Test all user flows

## Key Features

### User Authentication
- Email/password signup and login
- User profile with photo, name, rating
- Profile editing

### Ride Posting (Driver)
- Post trip with all details
- Edit/cancel trips
- View booking requests
- Accept/reject bookings

### Ride Searching (Passenger)
- Search by from/to/date
- Filter results
- View driver details
- Request booking

### Booking System
- Request seat
- Real-time booking status
- Booking history
- Upcoming/past tabs

### In-App Chat
- One-to-one messaging
- Real-time updates
- Available after booking confirmation

### UI Design
- Clean modern UI matching attached screenshots
- Custom colors and spacing
- Bottom navigation
- Dark mode support

## Future Expandability
- Code structure supports adding:
  - Payment integration
  - Live location tracking
  - Push notifications
  - Reviews and ratings
  - Trip history analytics
