import SwiftUI

struct SettingsSection<Content: View>: View {
    var title: String
    var icon: String? = nil
    var footer: String? = nil
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                if let icon { Image(systemName: icon) }
                Text(title)
            }
            .font(.footnote.weight(.bold))
            .textCase(.uppercase)
            .foregroundStyle(.secondary)
            .padding(.leading, 6)

            VStack(alignment: .leading, spacing: 14) {
                content
            }
            .liquidCard()

            if let footer {
                Text(footer)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 6)
            }
        }
    }
}

struct SliderRow: View {
    var title: String
    @Binding var value: Double
    var range: ClosedRange<Double>
    var step: Double = 0
    var format: (Double) -> String = { Fmt.plain($0, 2) }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(title)
                Spacer()
                Text(format(value))
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            GlassSlider(value: $value, range: range, step: step)
        }
    }
}

struct ToggleRow: View {
    var title: String
    var subtitle: String? = nil
    @Binding var isOn: Bool

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                if let subtitle {
                    Text(subtitle).font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer()
            GlassToggle(isOn: $isOn)
        }
    }
}

struct TextRow: View {
    var title: String
    @Binding var text: String
    var placeholder: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.subheadline)
            GlassTextField(placeholder: placeholder, text: $text)
        }
    }
}

struct NumberRow: View {
    var title: String
    @Binding var value: Double
    var footnote: String? = nil

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                if let footnote {
                    Text(footnote).font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer()
            GlassNumberField(value: $value)
        }
    }
}

struct PickerRow<T: Hashable>: View {
    var title: String
    @Binding var selection: T
    var options: [T]
    var label: (T) -> String
    var scrollable: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.subheadline)
            GlassSegmented(selection: $selection, options: options, label: label, scrollable: scrollable)
        }
    }
}

struct SymbolRow: View {
    var title: String
    @Binding var symbol: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: UIImage(systemName: symbol) == nil ? "questionmark.square.dashed" : symbol)
                .font(.title3)
                .frame(width: 40, height: 40)
                .liquidGlass(Circle())
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.caption).foregroundStyle(.secondary)
                GlassTextField(placeholder: "SF Symbol name", text: $symbol)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
        }
    }
}

struct SettingsPage<Content: View>: View {
    var title: String
    @ViewBuilder var content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                content
            }
            .padding(.horizontal)
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

extension Binding where Value == Int {
    var asDouble: Binding<Double> {
        Binding<Double>(get: { Double(wrappedValue) }, set: { wrappedValue = Int($0.rounded()) })
    }
}

extension Binding where Value == Double {
    func percent() -> Binding<Double> {
        Binding<Double>(get: { wrappedValue * 100 }, set: { wrappedValue = $0 / 100 })
    }
}
