import SwiftUI

struct ClipboardTabView: View {
    @ObservedObject var clipboard: ClipboardManager

    var body: some View {
        if clipboard.items.isEmpty {
            HStack(spacing: 14) {
                Image(systemName: "doc.on.clipboard")
                    .font(.system(size: 26, weight: .medium))
                    .foregroundStyle(.white.opacity(0.8))
                    .frame(width: 64, height: 64)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white.opacity(0.08)))
                Text("Vacío")
                    .font(.system(size: 15, weight: .semibold)).foregroundStyle(.white)
                Spacer()
            }
            .padding(.top, 24)
            .frame(maxHeight: .infinity, alignment: .top)
        } else {
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 10) {
                    ForEach(clipboard.items) { item in
                        ClipCard(item: item, clipboard: clipboard)
                    }
                }
                .padding(.vertical, 2)
            }
            .frame(height: 112)
        }
    }
}

struct ClipCard: View {
    let item: ClipItem
    @ObservedObject var clipboard: ClipboardManager

    private let side: CGFloat = 106
    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: 12, style: .continuous) }

    var body: some View {
        let copied = clipboard.lastCopiedID == item.id
        ZStack(alignment: .topTrailing) {
            content
                .frame(width: side, height: side)
                .background(Color.white.opacity(0.08))
                .clipShape(shape)
                .overlay(shape.strokeBorder(Color.white.opacity(0.1)))
                .overlay {
                    if copied {
                        ZStack {
                            Color.black.opacity(0.6)
                            VStack(spacing: 4) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 26)).foregroundStyle(.green)
                                Text("Copiado").font(.system(size: 11, weight: .semibold)).foregroundStyle(.white)
                            }
                        }
                        .clipShape(shape)
                        .transition(.opacity)
                    }
                }
                .contentShape(shape)
                .onTapGesture { clipboard.copy(item) }
                .onDrag { clipboard.dragProvider(for: item) }
                .help("Clic para copiar · Arrastra para soltar en otra app")

            Button { clipboard.remove(item) } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 15))
                    .foregroundStyle(.white.opacity(0.85), .black.opacity(0.55))
            }
            .buttonStyle(PressableStyle())
            .padding(4)
        }
        .animation(.easeOut(duration: 0.2), value: copied)
    }

    @ViewBuilder private var content: some View {
        switch item.kind {
        case .image:
            if let t = item.thumbnail {
                Image(nsImage: t).resizable().aspectRatio(contentMode: .fill)
                    .frame(width: side, height: side)
            }
        case .text(let s):
            VStack(alignment: .leading, spacing: 5) {
                Image(systemName: item.isLink ? "link" : "text.alignleft")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(item.isLink ? Color.blue : Color.white.opacity(0.5))
                Text(String(s.prefix(240)))
                    .font(.system(size: 11))
                    .foregroundStyle(item.isLink ? Color.blue.opacity(0.9) : Color.white.opacity(0.85))
                    .lineLimit(item.isLink ? 4 : 5)
                Spacer(minLength: 0)
            }
            .padding(8)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        case .files(let urls):
            VStack(spacing: 6) {
                if let icon = item.thumbnail {
                    Image(nsImage: icon).resizable().frame(width: 48, height: 48)
                }
                Text(urls.count == 1 ? urls[0].lastPathComponent : "\(urls.count) archivos")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.white.opacity(0.85))
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
            }
            .padding(6)
        }
    }
}

struct PeekView: View {
    let item: ClipItem
    let notchHeight: CGFloat

    var body: some View {
        VStack(spacing: 0) {
            Color.clear.frame(height: notchHeight)
            HStack(spacing: 10) {
                preview
                    .frame(width: 38, height: 38)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                VStack(alignment: .leading, spacing: 1) {
                    Text(item.title)
                        .font(.system(size: 12, weight: .semibold)).foregroundStyle(.white)
                    Text(subtitle)
                        .font(.system(size: 11)).foregroundStyle(.white.opacity(0.55))
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 16)).foregroundStyle(.green)
            }
            .padding(.horizontal, 14)
            .frame(maxHeight: .infinity)
        }
    }

    private var subtitle: String {
        if case .text(let s) = item.kind {
            return s.trimmingCharacters(in: .whitespacesAndNewlines)
                .components(separatedBy: .newlines).first ?? ""
        }
        return item.detail
    }

    @ViewBuilder private var preview: some View {
        switch item.kind {
        case .image:
            if let t = item.thumbnail { Image(nsImage: t).resizable().aspectRatio(contentMode: .fill) }
        case .files:
            if let t = item.thumbnail { Image(nsImage: t).resizable() }
        case .text:
            ZStack {
                Color.white.opacity(0.1)
                Image(systemName: item.isLink ? "link" : "text.alignleft")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(item.isLink ? Color.blue : Color.white.opacity(0.8))
            }
        }
    }
}
