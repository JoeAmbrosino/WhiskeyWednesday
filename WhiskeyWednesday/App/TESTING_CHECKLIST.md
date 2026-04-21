# Whiskey Wednesday iOS - Testing Checklist

## 🧪 Phase 1: Backend Cutover Tests

### Search Functionality
- [ ] Open Search tab
- [ ] Search for "Lagavulin" → Should return results from whiskeyweds.com
- [ ] Try semantic mode → Results should use Jina v5 embeddings
- [ ] Try fuzzy mode → Should use BM25 text search
- [ ] Try hybrid mode → Should combine multiple strategies
- [ ] Verify review count subtitle shows "Search from 4119 reviews"

### Favorites
- [ ] Login with username + email
- [ ] Search for a whiskey and favorite it
- [ ] Navigate to Favorites tab → Should appear
- [ ] Unfavorite → Should disappear
- [ ] Verify favorites sync to whiskeyweds.com backend

### Standards
- [ ] Open Standards tab
- [ ] Should see 4 source cards: SWA, Irish, JSLMA, TTB
- [ ] Tap a source → Should show categories
- [ ] Tap a category → Should show standard details
- [ ] Tap "Browse reviews matching this standard" → Should show filtered reviews

### Featured Whiskey
- [ ] Check Search tab for Featured Whiskey card
- [ ] Should display most recent pick from whiskeyweds.com
- [ ] Tap card → Should auto-search that whiskey

---

## 🤖 Phase 2: Bartender SSE Streaming Tests

### Basic Chat
- [ ] Open Bartender (tap floating button or navigate to tab)
- [ ] See hero with animated cocktail shaker
- [ ] Title should say "Rusty the Bartender"
- [ ] Welcome message should say "Hi! I'm Rusty, your whiskey bartender"

### SSE Connection
- [ ] Send message: "I want a smooth bourbon under $50"
- [ ] Should see loading indicator with animated shaker
- [ ] Connection should establish to `https://whiskeyweds.com/api/whiskey/bartender/chat`
- [ ] Should receive SSE events in order

### Thinking Steps Panel
- [ ] Watch thinking panel appear with 6 steps:
  1. Cocktails (spinner initially)
  2. Distilleries (spinner initially)
  3. Trivia (spinner initially)
  4. Reviews (spinner initially)
  5. Context (spinner initially)
  6. Generating (spinner initially)
- [ ] Each step should flip to checkmark when complete
- [ ] Metadata should show "(N matches · Xms)"
- [ ] Panel should auto-collapse when generation starts
- [ ] Click header to re-expand → Should show full details

### Step Expansion
- [ ] Click a completed step row → Should expand
- [ ] Should see preview hits with title + snippet
- [ ] Preview should show top 3 results
- [ ] Click again → Should collapse

### Streaming Response
- [ ] Watch text appear word-by-word during delta events
- [ ] Should see "Streaming..." indicator below text
- [ ] Response should cite sources inline like `[DISTILLERY: Lagavulin]`
- [ ] Citations should render as colored chips
- [ ] When done → Text should be added to chat history

### Sources Panel
- [ ] Sources panel should appear after citations arrive
- [ ] Should show count: "Sources (N)"
- [ ] Click to expand → Should group by type:
  - 🏭 Distilleries
  - ⭐ Reviews
  - 🍸 Cocktails
  - 📚 Trivia
- [ ] Each group should show count badge
- [ ] Citations with URLs should have arrow icon
- [ ] Click arrow → Should open external link

### Error Handling
- [ ] Turn off WiFi mid-stream → Should show error message
- [ ] Reconnect → Next message should work
- [ ] Send empty message → Send button should be disabled

---

## 🎨 Phase 3: UI Enhancement Tests

### Animated Cocktail Shaker
- [ ] Shaker should rock ±16° continuously
- [ ] Droplets should fling out in 8 directions
- [ ] Animation should loop every 0.8 seconds
- [ ] Should appear in:
  - Hero section (when no messages)
  - Loading indicator (before streaming starts)

### Inline Citations
- [ ] Response should parse `[TYPE: Name]` patterns
- [ ] Should render as chips with:
  - Emoji icon
  - Type: Name text
  - Accent color background
- [ ] Citations should flow with text (wrap properly)
- [ ] Long citations should not overflow

### Collapsible Panels
- [ ] Thinking panel header should have chevron
- [ ] Click header → Panel toggles expand/collapse
- [ ] Chevron should rotate smoothly
- [ ] Sources panel should work the same way
- [ ] Collapsed state should show summary badge

### Auto-Scroll
- [ ] During streaming, view should auto-scroll to bottom
- [ ] Should scroll smoothly, not jump
- [ ] Manual scroll up should still work
- [ ] New delta events should keep scrolling

### Dark Mode
- [ ] All colors should look good in dark mode
- [ ] Gradients should be visible
- [ ] Citations should have good contrast
- [ ] Borders should be subtle but visible

---

## 📄 Phase 4: About Page Tests

### Navigation
- [ ] Open Profile tab
- [ ] Tap "About Whiskey Wednesday" button
- [ ] Should navigate to About page

### Content Sections
- [ ] **Hero**: Should show wineglass icon + gradient title
- [ ] **Mission**: Should mention AI-powered companion
- [ ] **Features**: Should list 6 features with icons:
  - Advanced Search
  - Browse & Discover
  - Whiskey Standards
  - Featured Whiskey of the Week
  - Personal Favorites
  - Rusty the Bartender
- [ ] **Data Sources**: Should mention 4,119 reviews, 23 standards, etc.
- [ ] **Technology**: Should list SwiftUI, Elasticsearch, Claude 4.6, SSE
- [ ] **Responsible Drinking**: Should have warning icon
- [ ] **Connect**: Should have whiskeyweds.com link
- [ ] **Copyright**: Should say "© 2025 Whiskey Wednesday"

### Formatting
- [ ] All text should be readable
- [ ] Cards should have borders
- [ ] Icons should align properly
- [ ] Bullet points should have accent color dots
- [ ] Link should have arrow icon

### External Link
- [ ] Tap whiskeyweds.com link
- [ ] Should open Safari
- [ ] Should navigate to https://whiskeyweds.com

---

## 🔄 Cross-Feature Integration Tests

### Favorites from Bartender
- [ ] Ask Rusty for recommendations
- [ ] Tap heart on a suggestion card → Should favorite
- [ ] Navigate to Favorites tab → Should appear
- [ ] Return to Bartender → Heart should be filled

### Search from Citations
- [ ] Get a response with `[REVIEW: Highland Park 12]`
- [ ] Tap citation chip
- [ ] (Future: should search for that whiskey)
- [ ] For now: should just display nicely

### Clear Chat
- [ ] Send several messages
- [ ] Tap refresh icon in toolbar
- [ ] Should clear all messages
- [ ] Should show welcome message again
- [ ] Thinking/sources panels should reset

---

## 📱 Device Tests

### iPhone SE (Small Screen)
- [ ] Thinking panel should not overwhelm screen
- [ ] Text should wrap properly
- [ ] Citations should flow correctly
- [ ] Scroll should work smoothly

### iPhone 15 Pro (Standard)
- [ ] All UI should look balanced
- [ ] Animations should be 60fps
- [ ] SSE should stream smoothly

### iPad (Large Screen)
- [ ] Cards should not stretch too wide
- [ ] Text should remain readable
- [ ] Panels should use space well

---

## 🚨 Known Issues to Watch For

1. **SSE Timeout**: Long streams might timeout after 5 minutes (URLSession config)
2. **Memory**: Watch for leaks during long chat sessions
3. **Reconnection**: SSE doesn't auto-reconnect if dropped mid-stream
4. **Citation Parsing**: Regex might miss edge cases like `[TYPE:Name]` (no space)
5. **Scroll Performance**: Large chat history might lag

---

## ✅ Success Criteria

- [ ] All search modes work via whiskeyweds.com
- [ ] Bartender streams responses in real-time
- [ ] Thinking panel shows 6 steps with live progress
- [ ] Citations render inline and in sources panel
- [ ] Animated shaker displays correctly
- [ ] About page matches web content
- [ ] No crashes or memory leaks
- [ ] Smooth 60fps animations

---

## 🐛 Bug Reporting Template

If you find issues, report them like this:

**Description**: Clear description of the problem  
**Steps to Reproduce**:
1. Step one
2. Step two
3. ...

**Expected**: What should happen  
**Actual**: What actually happened  
**Device**: iPhone/iPad model  
**iOS Version**: 17.x / 18.x  
**Console Logs**: Any error messages

---

## 🎯 Next Steps After Testing

1. Fix any bugs found
2. Add haptic feedback on key interactions
3. Add VoiceOver labels for accessibility
4. Implement citation tap actions (search)
5. Add SSE reconnection logic
6. Add offline mode / cached responses
7. Performance optimization for long sessions
8. Analytics to track feature usage

---

**Happy Testing! 🥃**
