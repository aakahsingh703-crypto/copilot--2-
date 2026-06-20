# Firestore Indexes Setup Guide

## Option 1: Deploy All Indexes at Once (Recommended - Easiest)

If you have Firebase CLI installed, you can deploy all indexes at once:

1. Open terminal/command prompt in your project directory
2. Run:
   ```bash
   firebase deploy --only firestore:indexes
   ```

This will create all 16 indexes automatically from the `firestore.indexes.json` file.

---

## Option 2: Create Indexes Manually in Firebase Console

If you prefer to create them manually, here's what to fill in for each index:

### Index 1: Emergency Contacts (user_id + is_primary)
- **Collection ID:** `emergency_contacts`
- **Field 1:** `user_id` - **Ascending**
- **Field 2:** `is_primary` - **Descending**
- **Query scopes:** Collection
- Click **Create**

### Index 2: Emergency Contacts (user_id + phone_number)
- **Collection ID:** `emergency_contacts`
- **Field 1:** `user_id` - **Ascending**
- **Field 2:** `phone_number` - **Ascending**
- **Query scopes:** Collection
- Click **Create**

### Index 3: Bookings (rideId + status)
- **Collection ID:** `bookings`
- **Field 1:** `rideId` - **Ascending**
- **Field 2:** `status` - **Ascending**
- **Query scopes:** Collection
- Click **Create**

### Index 4: Bookings (rideId + passengerId + status)
- **Collection ID:** `bookings`
- **Field 1:** `rideId` - **Ascending**
- **Field 2:** `passengerId` - **Ascending**
- Click **Add field**
- **Field 3:** `status` - **Ascending**
- **Query scopes:** Collection
- Click **Create**

### Index 5: Bookings (rideId + status + isLocked)
- **Collection ID:** `bookings`
- **Field 1:** `rideId` - **Ascending**
- **Field 2:** `status` - **Ascending**
- Click **Add field**
- **Field 3:** `isLocked` - **Ascending**
- **Query scopes:** Collection
- Click **Create**

### Index 6: Reviews (reviewed_user_id + created_at)
- **Collection ID:** `reviews`
- **Field 1:** `reviewed_user_id` - **Ascending**
- **Field 2:** `created_at` - **Descending**
- **Query scopes:** Collection
- Click **Create**

### Index 7: Reviews (reviewed_user_id + sentiment + created_at)
- **Collection ID:** `reviews`
- **Field 1:** `reviewed_user_id` - **Ascending**
- **Field 2:** `sentiment` - **Ascending**
- Click **Add field**
- **Field 3:** `created_at` - **Descending**
- **Query scopes:** Collection
- Click **Create**

### Index 8: Reviews (booking_id + reviewer_id + is_reviewing_driver)
- **Collection ID:** `reviews`
- **Field 1:** `booking_id` - **Ascending**
- **Field 2:** `reviewer_id` - **Ascending**
- Click **Add field**
- **Field 3:** `is_reviewing_driver` - **Ascending**
- **Query scopes:** Collection
- Click **Create**

### Index 9: Safety Sessions (user_id + is_active)
- **Collection ID:** `safety_sessions`
- **Field 1:** `user_id` - **Ascending**
- **Field 2:** `is_active` - **Ascending**
- **Query scopes:** Collection
- Click **Create**

### Index 10: Safety Events (user_id + timestamp)
- **Collection ID:** `safety_events`
- **Field 1:** `user_id` - **Ascending**
- **Field 2:** `timestamp` - **Descending**
- **Query scopes:** Collection
- Click **Create**

### Index 11: Vehicles (user_id + is_default)
- **Collection ID:** `vehicles`
- **Field 1:** `user_id` - **Ascending**
- **Field 2:** `is_default` - **Ascending**
- **Query scopes:** Collection
- Click **Create**

### Index 12: Safety Links (share_token)
- **Collection ID:** `safety_links`
- **Field 1:** `share_token` - **Ascending**
- **Query scopes:** Collection
- Click **Create**

### Index 13: Bookings (passengerId + status)
- **Collection ID:** `bookings`
- **Field 1:** `passengerId` - **Ascending**
- **Field 2:** `status` - **Ascending**
- **Query scopes:** Collection
- Click **Create**

### Index 14: Bookings (driverId + status)
- **Collection ID:** `bookings`
- **Field 1:** `driverId` - **Ascending**
- **Field 2:** `status` - **Ascending**
- **Query scopes:** Collection
- Click **Create**

### Index 15: Rides (driverId + status)
- **Collection ID:** `rides`
- **Field 1:** `driverId` - **Ascending**
- **Field 2:** `status` - **Ascending**
- **Query scopes:** Collection
- Click **Create**

### Index 16: Rides (driverId + isDraft)
- **Collection ID:** `rides`
- **Field 1:** `driverId` - **Ascending**
- **Field 2:** `isDraft` - **Ascending**
- **Query scopes:** Collection
- Click **Create**

---

## Notes:
- Index creation can take a few minutes depending on your data size
- You'll see the indexes appear in the "Indexes" tab once they're created
- If you get an error when running a query, Firebase will provide a link to create the required index automatically
- All indexes use "Collection" as the query scope (not "Collection Group")

