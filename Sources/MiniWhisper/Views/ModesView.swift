import SwiftUI

struct ModesView: View {
    @Binding var settings: ModesSettings
    var onSave: () -> Void

    @State private var newName = ""
    @State private var newPrompt = ""
    @State private var isAdding = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("AI Modes")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.secondary)
                    .textCase(.uppercase)
                    .tracking(0.5)

                Spacer()

                Toggle("", isOn: Binding(
                    get: { settings.enabled },
                    set: {
                        settings.enabled = $0
                        onSave()
                    }
                ))
                .toggleStyle(.switch)
                .controlSize(.small)
                .labelsHidden()
            }

            VStack(alignment: .leading, spacing: 8) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("LLM Endpoint (Ollama or OpenAI-compatible)")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                    TextField("http://localhost:11434", text: $settings.llmBaseURL)
                        .textFieldStyle(.roundedBorder)
                        .font(.system(size: 12))
                }

                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Model")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                        TextField("llama3.2 / gpt-4o-mini", text: $settings.llmModel)
                            .textFieldStyle(.roundedBorder)
                            .font(.system(size: 12))
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        Text("API Key (optional)")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                        SecureField("sk-...", text: Binding(
                            get: { settings.llmApiKey ?? "" },
                            set: { settings.llmApiKey = $0.isEmpty ? nil : $0 }
                        ))
                        .textFieldStyle(.roundedBorder)
                        .font(.system(size: 12))
                    }
                }
            }
            .onChange(of: settings.llmBaseURL) { _, _ in onSave() }
            .onChange(of: settings.llmModel) { _, _ in onSave() }
            .onChange(of: settings.llmApiKey) { _, _ in onSave() }

            Divider()

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Profiles")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(.secondary)
                        .textCase(.uppercase)

                    Spacer()

                    Button {
                        isAdding.toggle()
                    } label: {
                        Label(isAdding ? "Cancel" : "Add Mode", systemImage: isAdding ? "xmark" : "plus")
                            .font(.system(size: 11, weight: .medium))
                    }
                    .buttonStyle(.plain)
                    .foregroundColor(.accentColor)
                }

                if isAdding {
                    VStack(alignment: .leading, spacing: 6) {
                        TextField("Mode name (e.g. Slack, Code)", text: $newName)
                            .textFieldStyle(.roundedBorder)
                            .font(.system(size: 12))

                        TextField("System prompt...", text: $newPrompt, axis: .vertical)
                            .textFieldStyle(.roundedBorder)
                            .font(.system(size: 11))
                            .lineLimit(2...4)

                        Button("Save Mode") {
                            let name = newName.trimmingCharacters(in: .whitespacesAndNewlines)
                            let prompt = newPrompt.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !name.isEmpty, !prompt.isEmpty else { return }
                            let profile = ModeProfile(name: name, systemPrompt: prompt)
                            settings.profiles.append(profile)
                            settings.activeProfileId = profile.id
                            settings.enabled = true
                            onSave()
                            newName = ""
                            newPrompt = ""
                            isAdding = false
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                    }
                    .padding(8)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.primary.opacity(0.05))
                    )
                }

                ScrollView {
                    VStack(spacing: 4) {
                        ForEach(settings.profiles) { profile in
                            HStack(spacing: 8) {
                                Button {
                                    settings.activeProfileId = profile.id
                                    if !profile.isRaw { settings.enabled = true }
                                    onSave()
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: settings.activeProfileId == profile.id ? "checkmark.circle.fill" : "circle")
                                            .font(.system(size: 12))
                                            .foregroundColor(settings.activeProfileId == profile.id ? .accentColor : .secondary)

                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(profile.name)
                                                .font(.system(size: 12, weight: .medium))
                                                .foregroundColor(.primary)
                                            if !profile.isRaw {
                                                Text(profile.systemPrompt)
                                                    .font(.system(size: 10))
                                                    .foregroundColor(.secondary)
                                                    .lineLimit(1)
                                            }
                                        }
                                        Spacer()
                                    }
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)

                                if !profile.builtIn {
                                    Button {
                                        settings.profiles.removeAll { $0.id == profile.id }
                                        if settings.activeProfileId == profile.id, let first = settings.profiles.first {
                                            settings.activeProfileId = first.id
                                        }
                                        onSave()
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.system(size: 11))
                                            .foregroundColor(.secondary)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(settings.activeProfileId == profile.id ? Color.accentColor.opacity(0.1) : Color.clear)
                            )
                        }
                    }
                }
                .frame(maxHeight: 160)
            }
        }
        .padding(14)
        .frame(width: 320)
    }
}
