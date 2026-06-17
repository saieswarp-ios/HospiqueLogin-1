//
//  ContentView.swift
//  HospiqueLogin-1
//
//  Created by IOS DEV on 17/06/26.
//

import SwiftUI

struct AuthStore {
    private let usersKey = "hospique.users"

    // Users stored as [email: password]
    func loadUsers() -> [String: String] {
        let dict = UserDefaults.standard.dictionary(forKey: usersKey) as? [String: String]
        return dict ?? [:]
    }

    func saveUsers(_ users: [String: String]) {
        UserDefaults.standard.set(users, forKey: usersKey)
    }

    func register(email: String, password: String) throws {
        var users = loadUsers()
        let key = email.lowercased()
        if users[key] != nil { throw NSError(domain: "AuthStore", code: 1, userInfo: [NSLocalizedDescriptionKey: "Account already exists."]) }
        users[key] = password
        saveUsers(users)
    }

    func validate(email: String, password: String) -> Bool {
        let users = loadUsers()
        return users[email.lowercased()] == password
    }

    func resetPassword(email: String, newPassword: String) throws {
        var users = loadUsers()
        let key = email.lowercased()
        guard users[key] != nil else { throw NSError(domain: "AuthStore", code: 2, userInfo: [NSLocalizedDescriptionKey: "No account found for this email."]) }
        users[key] = newPassword
        saveUsers(users)
    }
}

struct ContentView: View {
    @State private var email: String = ""
    @State private var password: String = ""
    @State private var isSecure: Bool = true
    @State private var isLoading: Bool = false
    @State private var errorMessage: String? = nil

    @State private var showCreate: Bool = false
    @State private var showForgot: Bool = false
    @State private var isLoggedIn: Bool = false

    private let auth = AuthStore()

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                // Branding Header
                VStack(spacing: 8) {
                    Image(systemName: "cross.case.fill")
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(.white, .red)
                        .font(.system(size: 56))
                        .shadow(radius: 4)

                    Text("Hospique Pvt Ltd")
                        .font(.largeTitle).bold()
                        .foregroundStyle(.primary)

                    Text("Welcome back. Please sign in to continue.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 40)

                // Form Fields
                VStack(spacing: 16) {
                    // Email
                    HStack(spacing: 12) {
                        Image(systemName: "envelope")
                            .foregroundStyle(.secondary)
                        TextField("Email", text: $email)
                            .textInputAutocapitalization(.never)
                            .keyboardType(.emailAddress)
                            .textContentType(.username)
                            .autocorrectionDisabled()
                            .onChange(of: email) { _ in
                                isLoggedIn = false
                                errorMessage = nil
                            }
                    }
                    .padding(14)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                    // Password
                    HStack(spacing: 12) {
                        Image(systemName: "lock")
                            .foregroundStyle(.secondary)
                        Group {
                            if isSecure {
                                SecureField("Password", text: $password)
                                    .onChange(of: password) { _ in
                                        isLoggedIn = false
                                        errorMessage = nil
                                    }
                                    .textContentType(.password)
                            } else {
                                TextField("Password", text: $password)
                                    .onChange(of: password) { _ in
                                        isLoggedIn = false
                                        errorMessage = nil
                                    }
                                    .textContentType(.password)
                            }
                        }
                        Button(action: { isSecure.toggle() }) {
                            Image(systemName: isSecure ? "eye.slash" : "eye")
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(14)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                    // Error message
                    if let errorMessage {
                        Text(errorMessage)
                            .font(.footnote)
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    // Login button
                    Button(action: login) {
                        HStack {
                            if isLoading {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Image(systemName: "arrow.right.circle.fill")
                                Text("Sign In")
                                    .fontWeight(.semibold)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
                    .disabled(isLoading)

                    // Forgot password + Create account (placeholders)
                    HStack {
                        Button("Forgot Password?") {
                            showForgot = true
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(.secondary)

                        Spacer()

                        Button("Create Account") {
                            showCreate = true
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(.secondary)
                    }
                    .padding(.top, 4)

                    if isLoggedIn {
                        VStack(spacing: 8) {
                            HStack(spacing: 8) {
                                Image(systemName: "checkmark.seal.fill").foregroundStyle(.green)
                                Text("Logged in as \(email)")
                                    .foregroundStyle(.green)
                                    .font(.subheadline)
                            }
                            Button("Log Out") {
                                withAnimation {
                                    isLoggedIn = false
                                    // Keep email for convenience; clear password
                                    password = ""
                                    errorMessage = nil
                                }
                            }
                            .buttonStyle(.borderless)
                        }
                    }
                }

                Spacer()

                // Footer / Legal
                Text("© \(Calendar.current.component(.year, from: Date())) Hospique Pvt Ltd. All rights reserved.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 8)
            }
            .padding(.horizontal, 24)
            .background(
                LinearGradient(colors: [Color(.systemBackground), Color(.secondarySystemBackground)], startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
            )
            .navigationTitle("Login")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    // Placeholder for help or info
                    Button {
                        // TODO: Present help
                    } label: {
                        Image(systemName: "questionmark.circle")
                    }
                    .disabled(isLoading)
                }
            }
            .sheet(isPresented: $showCreate) {
                CreateAccountView { email, password in
                    do {
                        try auth.register(email: email, password: password)
                        self.email = email
                        self.password = password
                        withAnimation { errorMessage = "Account created. You can now sign in." }
                    } catch {
                        withAnimation { errorMessage = error.localizedDescription }
                    }
                }
            }
            .sheet(isPresented: $showForgot) {
                ForgotPasswordView { email, newPassword in
                    do {
                        try auth.resetPassword(email: email, newPassword: newPassword)
                        if self.email.lowercased() == email.lowercased() { self.password = newPassword }
                        withAnimation { errorMessage = "Password updated. Please sign in." }
                    } catch {
                        withAnimation { errorMessage = error.localizedDescription }
                    }
                }
            }
        }
    }

    private func login() {
        withAnimation { errorMessage = nil }
        guard validate() else { return }

        isLoading = true
        // Simulate a network call. Replace with your auth API.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            isLoading = false
            if auth.validate(email: email, password: password) {
                withAnimation { errorMessage = nil }
                withAnimation { isLoggedIn = true }
            } else {
                withAnimation { isLoggedIn = false }
                withAnimation { errorMessage = "Invalid credentials. Please try again." }
            }
        }
    }

    private func validate() -> Bool {
        if email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            withAnimation { errorMessage = "Please enter your email." }
            return false
        }
        if !email.contains("@") || !email.contains(".") {
            withAnimation { errorMessage = "Please enter a valid email address." }
            return false
        }
        if password.isEmpty {
            withAnimation { errorMessage = "Please enter your password." }
            return false
        }
        return true
    }
}

#Preview {
    ContentView()
}

struct CreateAccountView: View {
    var onCreate: (String, String) -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var email: String = ""
    @State private var password: String = ""
    @State private var confirm: String = ""
    
    @FocusState private var focusedField: Field?
    private enum Field: Hashable { case email, password, confirm }

    var body: some View {
        NavigationStack {
            Form {
                Section("Account") {
                    TextField("Email", text: $email)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.emailAddress)
                        .textContentType(.username)
                        .autocorrectionDisabled()
                        .focused($focusedField, equals: .email)
                    SecureField("Password", text: $password)
                        .focused($focusedField, equals: .password)
                        .textContentType(.newPassword)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                        .privacySensitive()
                    SecureField("Confirm Password", text: $confirm)
                        .focused($focusedField, equals: .confirm)
                        .textContentType(.oneTimeCode)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                        .privacySensitive()
                }
            }
            .onAppear { focusedField = .email }
            .navigationTitle("Create Account")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") { create() }
                        .disabled(!canSubmit)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Prev") { moveFocusPrevCreate() }
                    Button("Next") { moveFocusNextCreate() }
                    Button("Done") { focusedField = nil }
                }
            }
        }
    }

    private var canSubmit: Bool {
        !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        email.contains("@") && email.contains(".") &&
        password.count >= 4 && password == confirm
    }

    private func create() {
        guard canSubmit else { return }
        do {
            onCreate(email, password)
            dismiss()
        }
    }
    
    private func moveFocusNextCreate() {
        switch focusedField {
        case .email: focusedField = .password
        case .password: focusedField = .confirm
        default: focusedField = nil
        }
    }

    private func moveFocusPrevCreate() {
        switch focusedField {
        case .confirm: focusedField = .password
        case .password: focusedField = .email
        default: break
        }
    }
}

struct ForgotPasswordView: View {
    var onReset: (String, String) -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var email: String = ""
    @State private var newPassword: String = ""
    @State private var confirm: String = ""
    
    @FocusState private var focusedField: Field?
    private enum Field: Hashable { case email, newPassword, confirm }

    var body: some View {
        NavigationStack {
            Form {
                Section("Reset Password") {
                    TextField("Email", text: $email)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.emailAddress)
                        .textContentType(.username)
                        .autocorrectionDisabled()
                        .focused($focusedField, equals: .email)
                    SecureField("New Password", text: $newPassword)
                        .focused($focusedField, equals: .newPassword)
                        .textContentType(.newPassword)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                        .privacySensitive()
                    SecureField("Confirm New Password", text: $confirm)
                        .focused($focusedField, equals: .confirm)
                        .textContentType(.oneTimeCode)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                        .privacySensitive()
                }
            }
            .onAppear { focusedField = .email }
            .navigationTitle("Forgot Password")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Update") { reset() }
                        .disabled(!canSubmit)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Prev") { moveFocusPrevForgot() }
                    Button("Next") { moveFocusNextForgot() }
                    Button("Done") { focusedField = nil }
                }
            }
        }
    }

    private var canSubmit: Bool {
        !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        email.contains("@") && email.contains(".") &&
        newPassword.count >= 4 && newPassword == confirm
    }

    private func reset() {
        guard canSubmit else { return }
        onReset(email, newPassword)
        dismiss()
    }
    
    private func moveFocusNextForgot() {
        switch focusedField {
        case .email: focusedField = .newPassword
        case .newPassword: focusedField = .confirm
        default: focusedField = nil
        }
    }

    private func moveFocusPrevForgot() {
        switch focusedField {
        case .confirm: focusedField = .newPassword
        case .newPassword: focusedField = .email
        default: break
        }
    }
}

