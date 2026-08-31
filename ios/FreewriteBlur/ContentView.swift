import SwiftUI
import UIKit

struct ContentView: View {
    @StateObject private var store = EntryStore()
    @StateObject private var focus = FocusManager()

    @State private var text: String = ""
    @State private var selectedEntryId: UUID? = nil

    // Style
    @State private var colorScheme: ColorScheme
    @State private var fontSize: CGFloat = 18
    @State private var selectedFont: String = "Lato-Regular"
    let fontSizes: [CGFloat] = [16, 18, 20, 22, 24, 26]

    // Timer
    @State private var timeRemaining: Int = 900
    @State private var timerDuration: Int = 900
    @State private var timerIsRunning = false
    @State private var navHidden = false
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    // Modes
    @State private var isPrivacyBlurred = false
    @State private var backspaceDisabled = false

    // Sheets
    @State private var showingHistory = false
    @State private var showingChatMenu = false
    @State private var showingFocusSheet = false
    @State private var showCopiedToast = false

    @State private var placeholderText = "what should we write about today?"

    private let welcomeText = """


    hi. this is freewrite for your phone.

    tap the timer, then write for 15 minutes without stopping. don't edit. don't judge. just keep your fingers moving.

    the eye icon blurs your words so nobody around you can read them. the bell icon starts a focus session and helps you silence notifications.

    tap the plus to start your own entry.
    """

    private let aiChatPrompt = """
    below is my journal entry. wyt? talk through it with me like a friend. don't therpaize me and give me a whole breakdown, don't repeat my thoughts with headings. really take all of this, and tell me back stuff truly as if you're an old homie.

    Keep it casual, dont say yo, help me make new connections i don't see, comfort, validate, challenge, all of it. dont be afraid to say a lot. format with markdown headings if needed.

    do not just go through every single thing i say, and say it back to me. you need to proccess everythikng is say, make connections i don't see it, and deliver it all back to me as a story that makes me feel what you think i wanna feel. thats what the best therapists do.

    ideally, you're style/tone should sound like the user themselves. it's as if the user is hearing their own tone but it should still feel different, because you have different things to say and don't just repeat back they say.

    else, start by saying, "hey, thanks for showing me this. my thoughts:"

    my entry:
    """

    private let claudePrompt = """
    Take a look at my journal entry below. I'd like you to analyze it and respond with deep insight that feels personal, not clinical.
    Imagine you're not just a friend, but a mentor who truly gets both my tech background and my psychological patterns. I want you to uncover the deeper meaning and emotional undercurrents behind my scattered thoughts.
    Keep it casual, dont say yo, help me make new connections i don't see, comfort, validate, challenge, all of it. dont be afraid to say a lot. format with markdown headings if needed.
    Use vivid metaphors and powerful imagery to help me see what I'm really building. Organize your thoughts with meaningful headings that create a narrative journey through my ideas.
    Don't just validate my thoughts - reframe them in a way that shows me what I'm really seeking beneath the surface. Go beyond the product concepts to the emotional core of what I'm trying to solve.
    Be willing to be profound and philosophical without sounding like you're giving therapy. I want someone who can see the patterns I can't see myself and articulate them in a way that feels like an epiphany.
    Start with 'hey, thanks for showing me this. my thoughts:' and then use markdown headings to structure your response.

    Here's my journal entry:
    """

    init() {
        let saved = UserDefaults.standard.string(forKey: "colorScheme") ?? "light"
        _colorScheme = State(initialValue: saved == "dark" ? .dark : .light)
    }

    private var isDark: Bool { colorScheme == .dark }
    private var background: Color { isDark ? .black : .white }
    private var navColor: Color { .gray }

    private var timerText: String {
        let m = timeRemaining / 60
        let s = timeRemaining % 60
        return String(format: "%d:%02d", m, s)
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            background.ignoresSafeArea()

            FreewriteTextView(
                text: $text,
                fontName: selectedFont,
                fontSize: fontSize,
                isDark: isDark,
                backspaceDisabled: backspaceDisabled
            )
            .blur(radius: isPrivacyBlurred ? 7 : 0)
            .animation(.easeInOut(duration: 0.2), value: isPrivacyBlurred)

            if text.isEmpty && !isPrivacyBlurred {
                Text(placeholderText)
                    .font(entryFont(size: fontSize))
                    .foregroundColor(.gray.opacity(isDark ? 0.6 : 0.5))
                    .padding(.top, 24)
                    .padding(.leading, 17)
                    .allowsHitTesting(false)
            }

            if showCopiedToast {
                VStack {
                    Spacer()
                    Text("Prompt copied. Paste it in the app.")
                        .font(.system(size: 13))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(.thinMaterial, in: Capsule())
                        .padding(.bottom, 80)
                }
                .frame(maxWidth: .infinity)
                .transition(.opacity)
            }
        }
        .safeAreaInset(edge: .bottom) { bottomNav }
        .preferredColorScheme(colorScheme)
        .statusBarHidden(timerIsRunning)
        .onReceive(timer) { _ in
            guard timerIsRunning else { return }
            if timeRemaining > 0 {
                timeRemaining -= 1
                if timeRemaining == 0 {
                    timerIsRunning = false
                    withAnimation { navHidden = false }
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                }
            }
        }
        .onChange(of: text) {
            guard let id = selectedEntryId,
                  let entry = store.entries.first(where: { $0.id == id }) else { return }
            store.save(entry: entry, text: text)
        }
        .onAppear { setupInitialEntry() }
        .sheet(isPresented: $showingHistory) {
            HistoryView(
                store: store,
                selectedEntryId: $selectedEntryId,
                isDark: isDark
            ) { entry in
                text = store.loadText(entry: entry)
            }
        }
        .sheet(isPresented: $showingFocusSheet) { focusSheet }
        .confirmationDialog("Chat about this entry", isPresented: $showingChatMenu, titleVisibility: .visible) {
            Button("ChatGPT") { openChat(base: "https://chat.openai.com/?m=", prompt: aiChatPrompt) }
            Button("Claude") { openChat(base: "https://claude.ai/new?q=", prompt: claudePrompt) }
            Button("Copy prompt") { copyPrompt() }
            Button("Cancel", role: .cancel) {}
        }
    }

    // MARK: - Bottom nav

    private var bottomNav: some View {
        ZStack {
            if navHidden {
                HStack {
                    Spacer()
                    Button {
                        withAnimation { navHidden = false }
                    } label: {
                        Text(timerText)
                            .font(.system(size: 14, weight: .medium).monospacedDigit())
                            .foregroundColor(navColor.opacity(0.6))
                    }
                    .padding(.trailing, 20)
                    .padding(.bottom, 6)
                }
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        // Timer: tap = start/stop, hold menu = durations + reset
                        Menu {
                            ForEach([5, 10, 15, 25], id: \.self) { m in
                                Button("\(m) minutes") {
                                    timerDuration = m * 60
                                    timeRemaining = m * 60
                                    timerIsRunning = false
                                }
                            }
                            Button("Reset") {
                                timeRemaining = timerDuration
                                timerIsRunning = false
                            }
                        } label: {
                            Text(timerText)
                                .font(.system(size: 14).monospacedDigit())
                                .foregroundColor(timerIsRunning ? (isDark ? .white : .black) : navColor)
                        } primaryAction: {
                            toggleTimer()
                        }

                        dot

                        // Privacy blur
                        iconButton(isPrivacyBlurred ? "eye.slash" : "eye", active: isPrivacyBlurred) {
                            isPrivacyBlurred.toggle()
                        }
                        .keyboardShortcut("b", modifiers: [.command, .shift])

                        dot

                        // Focus / DND session
                        iconButton(focus.sessionActive ? "bell.slash.fill" : "bell.slash", active: focus.sessionActive) {
                            focus.toggleSession()
                            if focus.sessionActive { showingFocusSheet = true }
                        }

                        dot

                        // Backspace toggle
                        iconButton("delete.left", active: backspaceDisabled) {
                            backspaceDisabled.toggle()
                        }

                        dot

                        Button("Chat") { showingChatMenu = true }
                            .font(.system(size: 14))
                            .foregroundColor(navColor)

                        dot

                        iconButton(isDark ? "sun.max" : "moon.stars", active: false) { toggleTheme() }

                        dot

                        iconButton("plus", active: false) { newEntry() }

                        dot

                        iconButton("clock", active: false) { showingHistory = true }

                        dot

                        // Font controls (scroll right to reach them, like the mac nav)
                        Button("\(Int(fontSize))px") { cycleFontSize() }
                            .font(.system(size: 14))
                            .foregroundColor(navColor)
                        dot
                        fontButton("Lato", font: "Lato-Regular")
                        dot
                        fontButton("Arial", font: "Arial")
                        dot
                        fontButton("System", font: "System")
                        dot
                        fontButton("Serif", font: "Times New Roman")
                        dot
                        Button("Random") { pickRandomFont() }
                            .font(.system(size: 14))
                            .foregroundColor(navColor)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                }
                .background(background.opacity(0.95))
            }
        }
        .animation(.easeInOut(duration: 0.3), value: navHidden)
    }

    private var dot: some View {
        Text("•").foregroundColor(.gray.opacity(0.5)).font(.system(size: 12))
    }

    private func fontButton(_ label: String, font: String) -> some View {
        Button(label) { selectedFont = font }
            .font(.system(size: 14))
            .foregroundColor(selectedFont == font ? (isDark ? .white : .black) : navColor)
    }

    private func iconButton(_ systemName: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(active ? (isDark ? .white : .black) : navColor)
                .frame(width: 24, height: 20)
        }
    }

    // MARK: - Focus sheet

    private var focusSheet: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Writing focus is on")
                .font(.title3.bold())

            Label("The screen stays awake while you write.", systemImage: "sun.max")

            switch focus.systemFocusOn {
            case true:
                Label("Do Not Disturb is on. Notifications are silent.", systemImage: "moon.fill")
                    .foregroundColor(.green)
            case false:
                Label("Do Not Disturb is off.", systemImage: "bell")
                    .foregroundColor(.orange)
            default:
                Label("Freewrite cannot see your Focus status.", systemImage: "questionmark.circle")
                    .foregroundColor(.gray)
            }

            Text("iOS does not let apps switch Do Not Disturb for you. To silence notifications: swipe down from the top-right corner, tap Focus, then tap Do Not Disturb.")
                .font(.footnote)
                .foregroundColor(.secondary)

            HStack {
                Button("Check again") { focus.refreshFocusStatus() }
                    .buttonStyle(.bordered)
                Spacer()
                Button("Start writing") { showingFocusSheet = false }
                    .buttonStyle(.borderedProminent)
            }
        }
        .padding(24)
        .presentationDetents([.medium])
    }

    // MARK: - Actions

    private func entryFont(size: CGFloat) -> Font {
        selectedFont == "System" ? .system(size: size) : .custom(selectedFont, size: size)
    }

    private func cycleFontSize() {
        if let idx = fontSizes.firstIndex(of: fontSize) {
            fontSize = fontSizes[(idx + 1) % fontSizes.count]
        } else {
            fontSize = 18
        }
    }

    private func pickRandomFont() {
        let families = UIFont.familyNames.filter { !$0.hasPrefix(".") }
        if let family = families.randomElement() {
            selectedFont = family
        }
    }

    private func toggleTimer() {
        timerIsRunning.toggle()
        withAnimation { navHidden = timerIsRunning }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    private func toggleTheme() {
        colorScheme = isDark ? .light : .dark
        UserDefaults.standard.set(isDark ? "dark" : "light", forKey: "colorScheme")
    }

    private func newEntry() {
        let entry = store.createNewEntry()
        selectedEntryId = entry.id
        text = ""
        placeholderText = "what should we write about today?"
    }

    private func setupInitialEntry() {
        store.loadExistingEntries()
        if store.entries.isEmpty {
            let entry = store.createNewEntry(initialText: welcomeText)
            selectedEntryId = entry.id
            text = welcomeText
        } else if let first = store.entries.first {
            selectedEntryId = first.id
            text = store.loadText(entry: first)
        }
    }

    private func openChat(base: String, prompt: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let full = prompt + "\n\n" + trimmed
        guard let encoded = full.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              encoded.count < 6000,
              let url = URL(string: base + encoded) else {
            copyPrompt()
            return
        }
        UIApplication.shared.open(url)
    }

    private func copyPrompt() {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        UIPasteboard.general.string = aiChatPrompt + "\n\n" + trimmed
        withAnimation { showCopiedToast = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            withAnimation { showCopiedToast = false }
        }
    }
}
