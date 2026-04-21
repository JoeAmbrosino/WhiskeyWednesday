# Next Session Quick-Start Checklist

## ⚡ Quick Resume (5 minutes)

### 1. Pull Latest Code
```bash
cd /path/to/WhiskeyWednesday
git pull origin main
```

### 2. Clean & Rebuild
```bash
# Terminal
rm -rf ~/Library/Developer/Xcode/DerivedData
xcrun simctl erase all

# Xcode
⌘⇧K (Clean)
⌘B (Build)
⌘R (Run)
```

### 3. Verify Files in Target
- [ ] Click `BartenderStreamingViews.swift`
- [ ] Press `⌘⌥1`
- [ ] Check "Target Membership" is ✅

### 4. Test SSE Streaming
- [ ] Open Console (`⌘⇧Y`)
- [ ] Ask bartender: "I want a smooth bourbon"
- [ ] Look for: `🚀 SENDMESSAGE CALLED`
- [ ] Look for: `📋 PLAN event`
- [ ] Look for: `📍 STEP event`

### 5. Verify UI
- [ ] See cocktail shaker (NOT coffee cup)
- [ ] Thinking panel appears
- [ ] Steps complete with checkmarks
- [ ] Response streams word-by-word
- [ ] Sources panel appears

---

## 🐛 If Build Still Not Deploying

### Nuclear Option
```bash
# Kill everything
killall Xcode
killall Simulator

# Delete all caches
rm -rf ~/Library/Developer/Xcode/DerivedData
rm -rf ~/Library/Caches/com.apple.dt.Xcode

# Rebuild indexes
cd /path/to/project
rm -rf .build/
rm -rf build/

# Reopen and rebuild
open WhiskeyWednesday.xcodeproj
```

### Check File Actually Compiles
1. Build project (`⌘B`)
2. Click **Build Log** (hammer icon in toolbar)
3. Search for `BartenderStreamingViews`
4. Should see: `CompileSwiftSources ... BartenderStreamingViews.swift`

### If File Not Compiling
1. Right-click `BartenderStreamingViews.swift`
2. Select "Delete"
3. Choose "Remove Reference" (don't delete file)
4. Drag file back from Finder
5. Check "Copy items if needed"
6. Verify target is checked
7. Rebuild

---

## 📋 Current State Summary

**What Works:**
- ✅ Backend SSE streaming
- ✅ Events being received
- ✅ Response text appearing
- ✅ All code written and compiles

**What Doesn't Work:**
- ❌ New UI not deploying to device
- ❌ Still seeing old coffee cup icon
- ❌ Thinking panel not appearing

**Root Cause:**
- Build cache/deployment issue
- Code is correct, just not reaching device

---

## 🎯 Today's Goal

**Primary**: Get new UI to deploy
**Secondary**: Test all streaming features
**Stretch**: Add haptic feedback

**Success Criteria:**
- See animated cocktail shaker
- See thinking panel during streaming
- See step-by-step progress
- See inline citations
- See sources panel

---

## 📞 Need Help?

**Check These First:**
1. RESUMPTION_GUIDE.md - Full details
2. TESTING_CHECKLIST.md - Testing procedures
3. QUICK_START.md - Troubleshooting

**Key Files:**
- `SSEClient.swift` - SSE client
- `BartenderStreamingViews.swift` - UI components
- `ElasticSearchClient.swift` - View model
- `ContentView.swift` - Main views

**Console Debug Logs:**
- All logs start with emoji: 🚀 🔵 📡 ✅ 📦 📥 🎯 📋 📍 📚 ⚡ 💬 ✅
- Look for these to trace execution

---

## ⏱️ Time Estimates

- Clean & rebuild: **5 min**
- Verify deployment: **2 min**
- Test SSE flow: **3 min**
- Fix any issues: **10-20 min**
- Full testing: **15 min**

**Total**: ~30-45 min to get working

---

Good luck! You're 95% done! 🎉
