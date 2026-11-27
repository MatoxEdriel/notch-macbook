import SwiftUI

struct NotchView: View {
    @ObservedObject var vm: NotchViewModel
    @ObservedObject var music: MusicManager
    @ObservedObject var clipboard: ClipboardManager
    @ObservedObject var docker: DockerManager
    @ObservedObject var notes: NotesStore
    @ObservedObject var calculator: CalculatorModel
    @ObservedObject var wellness: WellnessManager
    @ObservedObject var settings: AppSettings

    var body: some View {
        let size = vm.contentSize
        VStack(spacing: 0) {
            ZStack(alignment: .top) {
                if vm.isExpanded {
                    ExpandedView(vm: vm, music: music, clipboard: clipboard, docker: docker,
                                 notes: notes, calculator: calculator, wellness: wellness, settings: settings)
                        .transition(.asymmetric(
                            insertion: .opacity.combined(with: .scale(scale: 0.85, anchor: .top))
                                .animation(.spring(response: 0.4, dampingFraction: 0.8).delay(0.06)),
                            removal: .opacity.animation(.easeOut(duration: 0.1))))
                } else if let peek = vm.peek {
                    Group {
                        switch peek {
                        case .clip(let item):
                            PeekView(item: item, notchHeight: vm.isIsland ? 0 : vm.notchSize.height)
                        case .wellness(let alert):
                            WellnessPeekView(alert: alert, notchHeight: vm.isIsland ? 0 : vm.notchSize.height)
                        }
                    }
                        .transition(.opacity.combined(with: .scale(scale: 0.9, anchor: .top)))
                } else if vm.showsLiveActivity {
                    CompactView(vm: vm, music: music)
                        .transition(.opacity)
                }
            }
            .frame(width: size.width, height: size.height, alignment: .top)
            .padding(.horizontal, vm.topRadius)
            .background(NotchBackground(vm: vm, music: music))
            .clipShape(outline)
            .overlay(vm.isIsland ? AnyView(outline.stroke(Color.white.opacity(0.14), lineWidth: 1)) : AnyView(EmptyView()))
            .shadow(color: .black.opacity(vm.isIsland ? 0.45 : (vm.isExpanded || vm.peek != nil ? 0.5 : 0)),
                    radius: vm.isIsland ? 18 : 16, y: 6)
        }
        .padding(.top, vm.topInset)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .animation(.spring(response: 0.42, dampingFraction: 0.76), value: vm.isExpanded)
        .animation(.spring(response: 0.4, dampingFraction: 0.82), value: vm.showsLiveActivity)
        .animation(.spring(response: 0.38, dampingFraction: 0.78), value: vm.peek?.id)
    }

    private var outline: AnyShape {
        vm.isIsland
            ? AnyShape(RoundedRectangle(cornerRadius: vm.islandRadius, style: .continuous))
            : AnyShape(NotchShape(topRadius: vm.topRadius, bottomRadius: vm.bottomRadius))
    }
}

struct IslandGlass: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let v = NSVisualEffectView()
        v.material = .hudWindow
        v.blendingMode = .behindWindow
        v.state = .active
        v.appearance = NSAppearance(named: .darkAqua)
        return v
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}

struct NotchBackground: View {
    @ObservedObject var vm: NotchViewModel
    @ObservedObject var music: MusicManager

    private static let dockerBlue = Color(red: 0.05, green: 0.45, blue: 0.95)

    var body: some View {
        let showDocker = vm.isExpanded && vm.tab == .docker
        let tint = showDocker ? Self.dockerBlue : music.backgroundTint
        let showTint = showDocker || (vm.isExpanded && vm.tab == .music && music.hasTrack)
        let start = UnitPoint(x: 0.5, y: vm.notchSize.height / vm.expandedSize.height)
        let k = showDocker ? 0.5 : 1.0
        ZStack {
            vm.isIsland ? Color.clear : Color.black
            LinearGradient(colors: [tint.opacity(0), tint.opacity(0.9 * k)],
                           startPoint: start, endPoint: .bottom)
            RadialGradient(colors: [tint.opacity(0.7 * k), tint.opacity(0)],
                           center: UnitPoint(x: showDocker ? 0.2 : 0.15, y: 0.7), startRadius: 0, endRadius: 260)
        }
        .opacity(showTint ? 1 : 0)
        .background {
            if vm.isIsland {
                ZStack {
                    IslandGlass()
                    Color.black.opacity(0.35)
                }
            } else {
                Color.black
            }
        }
        .animation(.easeInOut(duration: 0.6), value: tint)
        .animation(.easeInOut(duration: 0.3), value: showTint)
    }
}

struct CompactView: View {
    @ObservedObject var vm: NotchViewModel
    @ObservedObject var music: MusicManager

    var body: some View {
        HStack(spacing: 10) {
            ArtworkView(image: music.artwork, size: vm.contentSize.height - 10, radius: vm.isIsland ? 8 : 6)
            if vm.isIsland {
                Text(music.title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                Spacer()
            }
            Visualizer(isPlaying: music.isPlaying, color: music.accentColor, height: 12)
        }
        .padding(.horizontal, vm.isIsland ? 6 : 10)
        .padding(.trailing, vm.isIsland ? 8 : 0)
        .frame(height: vm.contentSize.height)
    }
}

struct ExpandedView: View {
    @ObservedObject var vm: NotchViewModel
    @ObservedObject var music: MusicManager
    @ObservedObject var clipboard: ClipboardManager
    @ObservedObject var docker: DockerManager
    @ObservedObject var notes: NotesStore
    @ObservedObject var calculator: CalculatorModel
    @ObservedObject var wellness: WellnessManager
    @ObservedObject var settings: AppSettings

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                HStack(spacing: 6) {
                    if settings.musicEnabled {
                        TabButton(symbol: "music.note", selected: vm.tab == .music) { vm.tab = .music }
                            .transition(.scale(scale: 0.5).combined(with: .opacity))
                    }
                    if settings.clipboardEnabled {
                        TabButton(symbol: "doc.on.clipboard", selected: vm.tab == .clipboard) { vm.tab = .clipboard }
                            .transition(.scale(scale: 0.5).combined(with: .opacity))
                    }
                    if settings.dockerEnabled {
                        TabButton(symbol: "shippingbox", selected: vm.tab == .docker) { vm.tab = .docker; docker.refresh() }
                            .transition(.scale(scale: 0.5).combined(with: .opacity))
                    }
                    if settings.notesEnabled {
                        TabButton(symbol: "note.text", selected: vm.tab == .notes) { vm.tab = .notes }
                            .transition(.scale(scale: 0.5).combined(with: .opacity))
                    }
                    if settings.calculatorEnabled {
                        TabButton(symbol: "plus.forwardslash.minus", selected: vm.tab == .calculator) { vm.tab = .calculator }
                            .transition(.scale(scale: 0.5).combined(with: .opacity))
                    }
                    if settings.wellnessEnabled {
                        TabButton(symbol: "drop.fill", selected: vm.tab == .wellness,
                                  badge: !wellness.pending.isEmpty) { vm.tab = .wellness }
                            .help("Bienestar")
                            .transition(.scale(scale: 0.5).combined(with: .opacity))
                    }
                }
                .frame(width: vm.headerSideWidth, alignment: .leading)
                .clipped()

                Spacer(minLength: 0)

                HStack(spacing: 6) {
                    if vm.tab == .clipboard && !clipboard.items.isEmpty {
                        Button { clipboard.clear() } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.6))
                                .frame(width: 26, height: 20)
                                .background(Capsule().fill(Color.white.opacity(0.1)))
                                .contentShape(Capsule())
                        }
                        .buttonStyle(PressableStyle())
                        .help("Borrar historial")
                        .transition(.opacity)
                    }
                    TimelineView(.everyMinute) { ctx in
                        Text(ctx.date, format: .dateTime.weekday(.abbreviated).day().hour().minute())
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.7))
                    .lineLimit(1)
                    TabButton(symbol: "gearshape", selected: vm.tab == .settings) { vm.tab = .settings }
                        .help("Configuración")
                }
                .frame(width: vm.headerSideWidth, alignment: .trailing)
            }
            .animation(.spring(response: 0.35, dampingFraction: 0.72),
                       value: [settings.musicEnabled, settings.clipboardEnabled, settings.dockerEnabled,
                              settings.notesEnabled, settings.calculatorEnabled, settings.wellnessEnabled])
            .padding(.horizontal, NotchViewModel.headerPadding)
            .frame(height: vm.notchSize.height)

            Group {
                switch vm.tab {
                case .music:
                    if music.hasTrack { PlayerView(music: music) } else { IdleView(music: music) }
                case .clipboard:
                    ClipboardTabView(clipboard: clipboard)
                case .docker:
                    DockerTabView(docker: docker)
                case .notes:
                    NotesTabView(store: notes)
                case .calculator:
                    CalculatorTabView(calc: calculator)
                case .wellness:
                    WellnessTabView(wellness: wellness)
                case .settings:
                    SettingsTabView(settings: settings)
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 22)
            .frame(maxHeight: .infinity, alignment: .bottom)
        }
    }
}
