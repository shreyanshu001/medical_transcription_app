# Testing Guide - Interruption Scenarios

This guide provides step-by-step instructions for testing the app's bulletproof interruption handling.

## Prerequisites

1. Backend running on `http://localhost:5000` (or `http://10.0.2.2:5000` on Android emulator)
2. Flutter app running on Android emulator or device
3. Test user ID: `doctor1` (or any non-empty string)
4. Test patient created in the app

## Test Scenario 1: Phone Call During Recording

### Objective
Verify that incoming calls automatically pause recording and resume after the call ends.

### Steps

1. **Start Recording**
   - Open app and login with test credentials
   - Create/select a patient
   - Click "Start Recording"
   - Let it record for 10 seconds

2. **Simulate Incoming Call**
   - Android Emulator: Use Android Studio's "Incoming Call" from Extended Controls
     - Open "Extended controls" (right sidebar)
     - Navigate to "Phone"
     - Click "Incoming call"
     - Accept the call in the app

3. **Verify Recording Pauses**
   - Observer: Recording status should change to "Paused"
   - Status label should show "On Call"
   - Microphone level should stop updating
   - Audio chunks should not be uploaded during call

4. **End Call**
   - Hang up the call (click the red hang-up button)

5. **Verify Recording Resumes**
   - Status should change back to "Recording"
   - Microphone level should resume updating
   - Audio chunks should resume uploading
   - User receives haptic feedback on resume

### Expected Outcome
✅ Recording auto-paused during call  
✅ Recording auto-resumed after call ended  
✅ No audio lost or duplicated  
✅ All chunks uploaded successfully  

### Verification
- Check backend for all uploaded chunks: `SELECT COUNT(*) FROM chunks WHERE session_id = '...' AND uploaded = 1`
- Expected: Total chunks = elapsed seconds (1 chunk per second)

---

## Test Scenario 2: App Switching

### Objective
Verify that recording continues in background when switching to other apps.

### Steps

1. **Start Recording**
   - Open app and login
   - Start recording on a patient
   - Let it record for 5 seconds

2. **Switch to Another App**
   - Press Home button to minimize app
   - Open Camera or another app
   - Let app run in background for 10 seconds

3. **Return to App**
   - Switch back to Medical Scribe app
   - Verify recording is still running

4. **Let Recording Complete**
   - Record for total 30 seconds
   - Stop recording

### Expected Outcome
✅ Recording continued in background  
✅ Chunks uploaded during background (check backend)  
✅ No data loss when returning to foreground  
✅ Total uploaded chunks = 30 (approx, depending on network)  

### Verification
- Check uploaded chunks in backend
- Verify no gaps in sequence numbers

---

## Test Scenario 3: Network Failure (Airplane Mode)

### Objective
Verify that chunks queue locally when network is unavailable and resume uploading when network is restored.

### Steps

1. **Start Recording**
   - Open app and login
   - Start recording
   - Let it record for 5 seconds (chunks uploading normally)

2. **Enable Airplane Mode**
   - Enable Airplane Mode (Settings → Airplane Mode)
   - Continue recording for 10 seconds
   - Observe: Pending chunks counter increases, uploaded chunks stay same

3. **Disable Airplane Mode**
   - Disable Airplane Mode
   - Wait 5 seconds for network reconnection

4. **Verify Upload Resume**
   - Pending chunks should decrease
   - Uploaded chunks should increase to total

5. **Stop Recording**
   - Stop recording after 30 total seconds

### Expected Outcome
✅ Chunks queued locally during network outage  
✅ Pending chunks visible in UI  
✅ Chunks automatically uploaded when network restored  
✅ No data loss  

### Verification
- Backend shows all 30 chunks uploaded
- No duplicate chunks
- Checksum validation passes

---

## Test Scenario 4: App Crash & Recovery

### Objective
Verify that unsent chunks persist and can be recovered on app restart.

### Steps

1. **Start Recording**
   - Open app and login
   - Start recording
   - Let it record for 10 seconds

2. **Simulate App Crash**
   - Enable Airplane Mode (to prevent chunk uploads)
   - Continue recording for another 10 seconds
   - Force quit the app:
     - Android: Settings → Apps → Medical Scribe → Force Stop
     - iOS: Swipe up from app switcher

3. **Restart App**
   - Open the app again
   - Expected: Shows recovery option or auto-recovers pending chunks

4. **Resume Session**
   - If recovery prompt: Click "Resume Upload"
   - Continue recording if needed
   - Stop recording

### Expected Outcome
✅ Pending chunks persisted to disk  
✅ App detected unsent chunks on restart  
✅ Automatic or manual recovery option available  
✅ All chunks eventually uploaded  

### Verification
- Backend has all chunks from before crash + new chunks
- No data loss

---

## Test Scenario 5: Combined: Call + Network Failure

### Objective
Verify handling of multiple interruptions simultaneously.

### Steps

1. **Start Recording**
   - Open app and login
   - Start recording

2. **Enable Airplane Mode**
   - Chunks start queueing

3. **Simulate Phone Call**
   - Recording should pause (even though network is down)

4. **End Call**
   - Recording resumes (still without network)

5. **Disable Airplane Mode**
   - Network restored
   - Queued chunks resume uploading

6. **Stop Recording**
   - Total recording time: ~30 seconds

### Expected Outcome
✅ All scenarios handle gracefully together  
✅ No data loss  
✅ UI remains responsive  

---

## Automated Test Checklist

- [ ] All chunks uploaded = Total recording seconds
- [ ] No duplicate chunks (check sequence numbers)
- [ ] Checksums match between app and backend
- [ ] No crashes during any scenario
- [ ] UI remains responsive
- [ ] Battery/CPU usage reasonable
- [ ] Memory doesn't leak over 5-min recording

---

## Backend Verification Commands

```bash
# Connect to SQLite database
sqlite3 data/medical_scribe.db

# List all sessions
SELECT id, status, total_chunks, uploaded_chunks FROM sessions;

# List chunks for a session
SELECT seq_no, filename, checksum, uploaded FROM chunks WHERE session_id = 'SESSION_ID' ORDER BY seq_no;

# Count uploaded chunks
SELECT COUNT(*) FROM chunks WHERE session_id = 'SESSION_ID' AND uploaded = 1;

# Verify all chunks exist on disk
ls -la data/uploads/ | wc -l
```

---

## Debugging Tips

### If chunks not uploading
1. Check network connectivity: `adb shell ping 10.0.2.2`
2. Check backend logs for errors
3. Verify token is valid: `SharedPreferences → jwt_token`
4. Check microphone permissions in Android/iOS settings

### If recording stops unexpectedly
1. Check if call intercepted (haptic feedback/notification should show)
2. Verify foreground service running: `adb shell ps | grep medical`
3. Check app isn't being killed by system: `adb logcat | grep -i killed`

### If app crashes
1. Check logcat for errors: `adb logcat | grep -i "FATAL\|Exception\|Error"`
2. Verify permissions granted
3. Check storage space: `adb shell df /data`

---

## Performance Benchmarks

- **Recording Duration**: 5 minutes (300 seconds) = 300 chunks
- **Upload Success Rate**: 99%+ (with retry)
- **Chunk Upload Latency**: <2 seconds per chunk
- **Battery Impact**: <5% drain for 5-min recording
- **Memory Usage**: <150MB peak

---

## Success Criteria

All 5 scenarios pass ✅  
No data loss ✅  
Recovery from interruptions automatic ✅  
UI responsive throughout ✅  
Backend database consistent ✅  
