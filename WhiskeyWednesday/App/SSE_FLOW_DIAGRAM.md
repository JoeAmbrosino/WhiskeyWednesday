# Whiskey Wednesday - SSE Event Flow Diagram

```
┌─────────────────────────────────────────────────────────────────────────┐
│                          iOS App - Bartender UI                         │
└─────────────────────────────────────────────────────────────────────────┘

User Action: "I want a smooth bourbon under $50" 🗣️
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────────────┐
│  BartenderViewModel.sendMessage()                                       │
│  • Add user message to chat                                             │
│  • Clear previous streaming state                                       │
│  • Build request with conversation history                              │
└─────────────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────────────┐
│  SSEClient.connect()                                                    │
│  POST https://whiskeyweds.com/api/whiskey/bartender/chat                │
│  Body: {                                                                │
│    "message": "I want a smooth bourbon under $50",                      │
│    "history": [{role: "user", content: "..."}, ...]                     │
│  }                                                                      │
└─────────────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────────────┐
│                    Cloudflare Worker (Backend)                          │
│  • Validates request                                                    │
│  • Searches 4 Elasticsearch indices in parallel                         │
│  • Streams results via SSE as they complete                             │
│  • Sends to Claude 4.6 Sonnet via Elastic inference                     │
│  • Streams Claude response                                              │
└─────────────────────────────────────────────────────────────────────────┘
                              │
                              ▼
═════════════════════════════════════════════════════════════════════════════
                          SSE EVENT STREAM
═════════════════════════════════════════════════════════════════════════════

EVENT 1: plan
────────────────────────────────────────────────────────────────────────────
data: {"type":"plan","content":"Searching whiskey databases..."}

UI Update:
┌─────────────────────────────────────────────────────────┐
│ 🧠 Thinking                                      [v]    │
├─────────────────────────────────────────────────────────┤
│ Searching whiskey databases...                          │
│                                                          │
│ ⏳ 1. Cocktails         Loading...                      │
│ ⏳ 2. Distilleries      Loading...                      │
│ ⏳ 3. Trivia            Loading...                      │
│ ⏳ 4. Reviews           Loading...                      │
│ ⏳ 5. Context           Loading...                      │
│ ⏳ 6. Generating        Loading...                      │
└─────────────────────────────────────────────────────────┘


EVENT 2: step (Cocktails)
────────────────────────────────────────────────────────────────────────────
data: {"type":"step","number":1,"title":"Cocktails","count":3,"elapsed_ms":234,"preview":[...]}

UI Update:
┌─────────────────────────────────────────────────────────┐
│ 🧠 Thinking                                      [v]    │
├─────────────────────────────────────────────────────────┤
│ Searching whiskey databases...                          │
│                                                          │
│ ✅ 1. Cocktails         (3 matches · 234ms)      [>]   │
│ ⏳ 2. Distilleries      Loading...                      │
│ ⏳ 3. Trivia            Loading...                      │
│ ⏳ 4. Reviews           Loading...                      │
│ ⏳ 5. Context           Loading...                      │
│ ⏳ 6. Generating        Loading...                      │
└─────────────────────────────────────────────────────────┘


EVENT 3: step (Distilleries)
────────────────────────────────────────────────────────────────────────────
data: {"type":"step","number":2,"title":"Distilleries","count":5,"elapsed_ms":189,"preview":[...]}

UI Update:
┌─────────────────────────────────────────────────────────┐
│ 🧠 Thinking                                      [v]    │
├─────────────────────────────────────────────────────────┤
│ Searching whiskey databases...                          │
│                                                          │
│ ✅ 1. Cocktails         (3 matches · 234ms)      [>]   │
│ ✅ 2. Distilleries      (5 matches · 189ms)      [>]   │
│ ⏳ 3. Trivia            Loading...                      │
│ ⏳ 4. Reviews           Loading...                      │
│ ⏳ 5. Context           Loading...                      │
│ ⏳ 6. Generating        Loading...                      │
└─────────────────────────────────────────────────────────┘


EVENT 4: step (Trivia)
────────────────────────────────────────────────────────────────────────────
data: {"type":"step","number":3,"title":"Trivia","count":2,"elapsed_ms":312}

... (continues similarly for steps 3, 4, 5)


EVENT 5: context
────────────────────────────────────────────────────────────────────────────
data: {"type":"context","context_summary":"Found 18 total matches across databases"}

UI Update: (added to bottom of thinking panel)


EVENT 6: sources
────────────────────────────────────────────────────────────────────────────
data: {"type":"sources","citations":[
  {"id":"1","type":"DISTILLERY","name":"Buffalo Trace","url":"..."},
  {"id":"2","type":"REVIEW","name":"Eagle Rare 10","url":"..."},
  {"id":"3","type":"COCKTAIL","name":"Old Fashioned","url":"..."}
]}

UI Update: Sources panel appears
┌─────────────────────────────────────────────────────────┐
│ 📄 Sources (3)                                   [v]    │
├─────────────────────────────────────────────────────────┤
│ 🏭 Distilleries                                    1    │
│   • Buffalo Trace                                  ↗    │
│                                                          │
│ ⭐ Reviews                                          1    │
│   • Eagle Rare 10                                  ↗    │
│                                                          │
│ 🍸 Cocktails                                        1    │
│   • Old Fashioned                                  ↗    │
└─────────────────────────────────────────────────────────┘


EVENT 7: generating
────────────────────────────────────────────────────────────────────────────
data: {"type":"generating"}

UI Update: Thinking panel auto-collapses
┌─────────────────────────────────────────────────────────┐
│ 🧠 Thinking            18 matches grounded       [>]   │
└─────────────────────────────────────────────────────────┘

                    Response bubble appears below:
┌─────────────────────────────────────────────────────────┐
│                                                          │
│  ⏳ Streaming...                                        │
└─────────────────────────────────────────────────────────┘


EVENT 8-N: delta (multiple events)
────────────────────────────────────────────────────────────────────────────
data: {"type":"delta","text":"For"}
data: {"type":"delta","text":" a"}
data: {"type":"delta","text":" smooth"}
data: {"type":"delta","text":" bourbon"}
data: {"type":"delta","text":" under"}
data: {"type":"delta","text":" $50"}
data: {"type":"delta","text":","}
data: {"type":"delta","text":" I"}
data: {"type":"delta","text":" recommend"}
data: {"type":"delta","text":" "}
data: {"type":"delta","text":"[DISTILLERY: Buffalo Trace]"}
data: {"type":"delta","text":" Eagle"}
data: {"type":"delta","text":" Rare"}
data: {"type":"delta","text":" 10"}
... (continues)

UI Update: Text appears word-by-word
┌─────────────────────────────────────────────────────────┐
│  For a smooth bourbon under $50, I recommend            │
│  🏭 DISTILLERY: Buffalo Trace  Eagle Rare 10.           │
│  It's...                                                │
│                                                          │
│  ⏳ Streaming...                                        │
└─────────────────────────────────────────────────────────┘


FINAL EVENT: done
────────────────────────────────────────────────────────────────────────────
data: {"type":"done"}

UI Update: Message added to history
┌─────────────────────────────────────────────────────────┐
│  For a smooth bourbon under $50, I recommend            │
│  🏭 DISTILLERY: Buffalo Trace  Eagle Rare 10.           │
│  It's known for its smooth, approachable character      │
│  with notes of caramel and vanilla. At around $30-40,   │
│  it's an excellent value and perfect for sipping or     │
│  mixing in an 🍸 COCKTAIL: Old Fashioned .              │
│                                                          │
│  Would you like cocktail recipe suggestions?            │
│                                                          │
│                                              3:45 PM    │
└─────────────────────────────────────────────────────────┘

Sources panel remains visible below


═════════════════════════════════════════════════════════════════════════════
                        CODE FLOW (iOS App)
═════════════════════════════════════════════════════════════════════════════

SSEClient.swift
    ↓
connectStream(url: ..., onEvent: ...)
    ↓
URLSession.bytes(for: request)
    ↓
for try await byte in bytes {
    ↓ (buffer complete lines)
    ↓
    Parse "data: {json}\n"
    ↓
    JSONDecoder().decode(BartenderSSEEvent.self)
    ↓
    onEvent(event)  ──────────────┐
}                                 │
                                  ▼
                    BartenderViewModel.handleSSEEvent(event)
                                  │
                    ┌─────────────┴─────────────┬───────────────┬────────────┐
                    ▼                           ▼               ▼            ▼
                case .plan               case .step      case .sources   case .delta
                    │                           │               │            │
                    ▼                           ▼               ▼            ▼
            currentPlan = ...      currentThinkingSteps  currentSources  streamingText += ...
            showThinkingPanel         .update(step)      .append(...)
                    │                           │               │            │
                    └───────────────────────────┴───────────────┴────────────┘
                                            │
                                            ▼
                                    SwiftUI Re-renders
                                            │
                    ┌───────────────────────┴────────────────────┐
                    ▼                                            ▼
        BartenderView (ContentView.swift)     BartenderStreamingViews.swift
                    │                                            │
        ┌───────────┴─────────────┐              ┌──────────────┴──────────────┐
        ▼                         ▼              ▼                             ▼
  ThinkingStepsPanel      SourcesPanel   StreamingChatBubbleView   AnimatedCocktailShaker
        │                         │              │                             │
        ▼                         ▼              ▼                             ▼
  ThinkingStepRow         CitationRow    AttributedTextWithCitations    Particle Effects
        │                         │              │
        ▼                         ▼              ▼
  Preview Hits             External Links    InlineCitationView


═════════════════════════════════════════════════════════════════════════════
                          DATA MODELS
═════════════════════════════════════════════════════════════════════════════

BartenderSSEEvent (enum)
├── plan(String)
├── step(StepEvent)
│   └── number: Int, title: String, count: Int?, elapsedMs: Int?, preview: [PreviewHit]?
├── context(ContextEvent)
│   └── summary: String
├── sources(SourcesEvent)
│   └── citations: [Citation]
│       └── id: String, type: String, name: String, url: String?
├── generating
├── delta(String)
└── done


═════════════════════════════════════════════════════════════════════════════
                       STATE MANAGEMENT
═════════════════════════════════════════════════════════════════════════════

@Published Properties in BartenderViewModel:

┌─────────────────────────────────────────────────────────────────────────┐
│  Chat State                                                             │
├─────────────────────────────────────────────────────────────────────────┤
│  messages: [ChatMessage]          - Chat history                        │
│  currentInput: String              - Text field input                   │
│  isLoading: Bool                   - Before SSE connects                │
│  isStreaming: Bool                 - During SSE stream                  │
│  errorMessage: String?             - Error display                      │
└─────────────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────────────┐
│  SSE Streaming State                                                    │
├─────────────────────────────────────────────────────────────────────────┤
│  currentPlan: String               - Plan text from 'plan' event        │
│  currentThinkingSteps: [StepEvent] - 6 retrieval steps                  │
│  currentSources: [Citation]        - Citations from 'sources' event     │
│  streamingText: String             - Accumulated delta text             │
│  contextSummary: String            - Context summary text               │
└─────────────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────────────┐
│  UI State                                                               │
├─────────────────────────────────────────────────────────────────────────┤
│  showThinkingPanel: Bool           - Thinking panel visibility          │
│  thinkingPanelExpanded: Bool       - Expanded/collapsed state           │
│  sourcesPanelExpanded: Bool        - Sources expanded/collapsed         │
└─────────────────────────────────────────────────────────────────────────┘


═════════════════════════════════════════════════════════════════════════════
                          ANIMATION TIMELINE
═════════════════════════════════════════════════════════════════════════════

T=0.0s   User taps send
         └─> Animated shaker appears (loading)

T=0.2s   SSE connection established
         └─> 'plan' event received
             └─> Thinking panel appears with 6 spinner rows

T=0.5s   'step' event (Cocktails) received
         └─> Row 1 spinner → checkmark (fade animation)
             └─> Metadata updates: "(3 matches · 234ms)"

T=0.7s   'step' event (Distilleries) received
         └─> Row 2 spinner → checkmark

T=0.9s   'step' event (Trivia) received
         └─> Row 3 spinner → checkmark

T=1.2s   'step' event (Reviews) received
         └─> Row 4 spinner → checkmark

T=1.5s   'context' event received
         └─> Context summary added to bottom of panel

T=1.6s   'step' event (Context) received
         └─> Row 5 spinner → checkmark

T=1.8s   'sources' event received
         └─> Sources panel fades in below

T=2.0s   'generating' event received
         └─> Thinking panel auto-collapses (0.3s animation)
             └─> Summary badge appears: "18 matches grounded"

T=2.1s   'step' event (Generating) received
         └─> Row 6 spinner → checkmark (in collapsed state)

T=2.2s   First 'delta' event
         └─> Response bubble appears
             └─> "For" appears

T=2.3s   'delta' events continue (50-100ms intervals)
         └─> Text streams word by word
             └─> Auto-scroll keeps text visible

T=5.0s   'done' event received
         └─> "Streaming..." indicator disappears
             └─> Message added to chat history
                 └─> Input field re-enabled


═════════════════════════════════════════════════════════════════════════════

```
