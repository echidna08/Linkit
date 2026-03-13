import UIKit
import UniformTypeIdentifiers

@objc(ShareViewController)
class ShareViewController: UIViewController {
    
    private let appGroupId = "group.com.linkdrop.app"
    
    // 공유 데이터
    private var sharedURL: String?
    private var sharedText: String?
    private var sharedImagePath: String?
    
    // 폴더 목록
    private var folders: [[String: Any]] = []
    private var selectedFolderId: String?
    
    // UI
    private let dimView = UIView()
    private let sheetView = UIView()
    private var sheetBottomConstraint: NSLayoutConstraint!
    private let tableView = UITableView()
    private let headerLabel = UILabel()
    private let urlPreviewLabel = UILabel()
    private let cancelButton = UIButton(type: .system)
    
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        loadFolders()
        setupUI()
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        extractSharedData {
            self.showSheet()
        }
    }
    
    // MARK: - Load Folders
    
    private func loadFolders() {
        guard let userDefaults = UserDefaults(suiteName: appGroupId) else { return }
        if let savedFolders = userDefaults.array(forKey: "folders") as? [[String: Any]] {
            folders = savedFolders
        }
        // 기본 폴더가 없으면 추가
        if folders.isEmpty {
            folders = [["id": "default", "name": "기본 폴더"]]
        }
        selectedFolderId = folders.first?["id"] as? String
    }
    
    // MARK: - UI Setup
    
    private func setupUI() {
        // 딤 배경
        dimView.backgroundColor = UIColor.black.withAlphaComponent(0.0)
        dimView.frame = view.bounds
        dimView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(cancelTapped))
        dimView.addGestureRecognizer(tapGesture)
        view.addSubview(dimView)
        
        // 시트
        sheetView.backgroundColor = UIColor(white: 0.11, alpha: 1.0)
        sheetView.layer.cornerRadius = 20
        sheetView.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        sheetView.clipsToBounds = true
        view.addSubview(sheetView)
        
        sheetView.translatesAutoresizingMaskIntoConstraints = false
        sheetBottomConstraint = sheetView.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: 500)
        NSLayoutConstraint.activate([
            sheetView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            sheetView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            sheetBottomConstraint,
            sheetView.heightAnchor.constraint(lessThanOrEqualTo: view.heightAnchor, multiplier: 0.65)
        ])
        
        // 핸들 바
        let handleBar = UIView()
        handleBar.backgroundColor = UIColor(white: 0.4, alpha: 1.0)
        handleBar.layer.cornerRadius = 2.5
        sheetView.addSubview(handleBar)
        handleBar.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            handleBar.topAnchor.constraint(equalTo: sheetView.topAnchor, constant: 10),
            handleBar.centerXAnchor.constraint(equalTo: sheetView.centerXAnchor),
            handleBar.widthAnchor.constraint(equalToConstant: 40),
            handleBar.heightAnchor.constraint(equalToConstant: 5)
        ])
        
        // 헤더
        headerLabel.text = "폴더 선택"
        headerLabel.textColor = .white
        headerLabel.font = UIFont.systemFont(ofSize: 20, weight: .bold)
        sheetView.addSubview(headerLabel)
        headerLabel.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            headerLabel.topAnchor.constraint(equalTo: handleBar.bottomAnchor, constant: 16),
            headerLabel.leadingAnchor.constraint(equalTo: sheetView.leadingAnchor, constant: 20)
        ])
        
        // URL 미리보기
        urlPreviewLabel.textColor = UIColor(white: 0.5, alpha: 1.0)
        urlPreviewLabel.font = UIFont.systemFont(ofSize: 13)
        urlPreviewLabel.numberOfLines = 1
        urlPreviewLabel.lineBreakMode = .byTruncatingMiddle
        sheetView.addSubview(urlPreviewLabel)
        urlPreviewLabel.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            urlPreviewLabel.topAnchor.constraint(equalTo: headerLabel.bottomAnchor, constant: 4),
            urlPreviewLabel.leadingAnchor.constraint(equalTo: sheetView.leadingAnchor, constant: 20),
            urlPreviewLabel.trailingAnchor.constraint(equalTo: sheetView.trailingAnchor, constant: -20)
        ])
        
        // 테이블 뷰
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .none
        tableView.delegate = self
        tableView.dataSource = self
        tableView.register(FolderCell.self, forCellReuseIdentifier: "FolderCell")
        tableView.rowHeight = 56
        sheetView.addSubview(tableView)
        tableView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: urlPreviewLabel.bottomAnchor, constant: 16),
            tableView.leadingAnchor.constraint(equalTo: sheetView.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: sheetView.trailingAnchor),
            tableView.heightAnchor.constraint(equalToConstant: min(CGFloat(folders.count + 1) * 56, 280))
        ])
        
        // 취소 버튼
        cancelButton.setTitle("취소", for: .normal)
        cancelButton.titleLabel?.font = UIFont.systemFont(ofSize: 17, weight: .regular)
        cancelButton.setTitleColor(UIColor(white: 0.6, alpha: 1.0), for: .normal)
        cancelButton.addTarget(self, action: #selector(cancelTapped), for: .touchUpInside)
        sheetView.addSubview(cancelButton)
        cancelButton.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            cancelButton.topAnchor.constraint(equalTo: tableView.bottomAnchor, constant: 8),
            cancelButton.centerXAnchor.constraint(equalTo: sheetView.centerXAnchor),
            cancelButton.bottomAnchor.constraint(equalTo: sheetView.safeAreaLayoutGuide.bottomAnchor, constant: -12),
            cancelButton.heightAnchor.constraint(equalToConstant: 44)
        ])
    }
    
    // MARK: - Animations
    
    private func showSheet() {
        view.layoutIfNeeded()
        sheetBottomConstraint.constant = 0
        UIView.animate(withDuration: 0.35, delay: 0, usingSpringWithDamping: 0.9, initialSpringVelocity: 0.5) {
            self.dimView.backgroundColor = UIColor.black.withAlphaComponent(0.4)
            self.view.layoutIfNeeded()
        }
    }
    
    private func hideSheet(completion: @escaping () -> Void) {
        sheetBottomConstraint.constant = 500
        UIView.animate(withDuration: 0.25, animations: {
            self.dimView.backgroundColor = UIColor.black.withAlphaComponent(0.0)
            self.view.layoutIfNeeded()
        }) { _ in
            completion()
        }
    }
    
    // MARK: - Success Toast
    
    private func showSuccessAndClose() {
        // 시트를 성공 화면으로 변경
        for subview in sheetView.subviews {
            subview.alpha = 0
        }
        
        let successContainer = UIView()
        sheetView.addSubview(successContainer)
        successContainer.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            successContainer.centerXAnchor.constraint(equalTo: sheetView.centerXAnchor),
            successContainer.centerYAnchor.constraint(equalTo: sheetView.centerYAnchor, constant: -10),
        ])
        
        let checkConfig = UIImage.SymbolConfiguration(pointSize: 40, weight: .medium)
        let iconView = UIImageView(image: UIImage(systemName: "checkmark.circle.fill", withConfiguration: checkConfig))
        iconView.tintColor = UIColor(red: 0.19, green: 0.82, blue: 0.35, alpha: 1.0)
        iconView.contentMode = .scaleAspectFit
        successContainer.addSubview(iconView)
        iconView.translatesAutoresizingMaskIntoConstraints = false
        
        let label = UILabel()
        label.text = "저장 완료"
        label.textColor = .white
        label.font = UIFont.systemFont(ofSize: 17, weight: .semibold)
        label.textAlignment = .center
        successContainer.addSubview(label)
        label.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            iconView.topAnchor.constraint(equalTo: successContainer.topAnchor),
            iconView.centerXAnchor.constraint(equalTo: successContainer.centerXAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 48),
            iconView.heightAnchor.constraint(equalToConstant: 48),
            label.topAnchor.constraint(equalTo: iconView.bottomAnchor, constant: 12),
            label.centerXAnchor.constraint(equalTo: successContainer.centerXAnchor),
            label.bottomAnchor.constraint(equalTo: successContainer.bottomAnchor),
        ])
        
        successContainer.alpha = 0
        successContainer.transform = CGAffineTransform(scaleX: 0.8, y: 0.8)
        UIView.animate(withDuration: 0.3, delay: 0, usingSpringWithDamping: 0.7, initialSpringVelocity: 0.5) {
            successContainer.alpha = 1
            successContainer.transform = .identity
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            self.hideSheet {
                self.close()
            }
        }
    }
    
    // MARK: - Actions
    
    @objc private func cancelTapped() {
        hideSheet {
            self.close()
        }
    }
    
    private func selectFolder(at index: Int) {
        selectedFolderId = folders[index]["id"] as? String
        
        // UserDefaults에 저장
        saveToUserDefaults()
        
        // 성공 표시 후 닫기
        showSuccessAndClose()
    }
    
    private func showAddFolderAlert() {
        let alert = UIAlertController(title: "새 폴더", message: "폴더 이름을 입력하세요", preferredStyle: .alert)
        alert.addTextField { textField in
            textField.placeholder = "폴더 이름"
            textField.autocapitalizationType = .sentences
        }
        alert.addAction(UIAlertAction(title: "취소", style: .cancel))
        alert.addAction(UIAlertAction(title: "추가", style: .default) { [weak self] _ in
            guard let self = self,
                  let name = alert.textFields?.first?.text?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !name.isEmpty else { return }
            self.addNewFolder(name: name)
        })
        present(alert, animated: true)
    }
    
    private func addNewFolder(name: String) {
        let newId = UUID().uuidString
        let newFolder: [String: Any] = ["id": newId, "name": name]
        folders.append(newFolder)
        
        // App Group UserDefaults에 폴더 목록 저장
        if let userDefaults = UserDefaults(suiteName: appGroupId) {
            userDefaults.set(folders, forKey: "folders")
            
            // 앱에 새 폴더 생성을 알리기 위한 데이터 저장
            var pendingFolders = userDefaults.array(forKey: "pendingNewFolders") as? [[String: Any]] ?? []
            pendingFolders.append(newFolder)
            userDefaults.set(pendingFolders, forKey: "pendingNewFolders")
            userDefaults.synchronize()
        }
        
        selectedFolderId = newId
        
        // 테이블뷰 높이 업데이트 + 리로드
        tableView.constraints.forEach { constraint in
            if constraint.firstAttribute == .height {
                constraint.constant = min(CGFloat(folders.count + 1) * 56, 280)
            }
        }
        tableView.reloadData()
    }
    
    // MARK: - Data Extraction
    
    private func extractSharedData(completion: @escaping () -> Void) {
        guard let extensionItems = extensionContext?.inputItems as? [NSExtensionItem] else {
            completion()
            return
        }
        
        let group = DispatchGroup()
        
        for item in extensionItems {
            guard let attachments = item.attachments else { continue }
            
            for attachment in attachments {
                if attachment.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
                    group.enter()
                    attachment.loadItem(forTypeIdentifier: UTType.url.identifier, options: nil) { (data, error) in
                        defer { group.leave() }
                        if let url = data as? URL {
                            self.sharedURL = url.absoluteString
                        }
                    }
                } else if attachment.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) {
                    group.enter()
                    attachment.loadItem(forTypeIdentifier: UTType.plainText.identifier, options: nil) { (data, error) in
                        defer { group.leave() }
                        if let text = data as? String {
                            if let url = self.extractURL(from: text) {
                                self.sharedURL = url
                            } else {
                                self.sharedText = text
                            }
                        }
                    }
                } else if attachment.hasItemConformingToTypeIdentifier(UTType.image.identifier) {
                    group.enter()
                    attachment.loadItem(forTypeIdentifier: UTType.image.identifier, options: nil) { (data, error) in
                        defer { group.leave() }
                        if let url = data as? URL {
                            self.sharedImagePath = self.saveImageToAppGroup(from: url)
                        } else if let image = data as? UIImage {
                            self.sharedImagePath = self.saveUIImageToAppGroup(image: image)
                        }
                    }
                }
            }
        }
        
        group.notify(queue: .main) {
            // URL 미리보기 업데이트
            self.urlPreviewLabel.text = self.sharedURL ?? self.sharedText ?? "이미지"
            completion()
        }
    }
    
    // MARK: - Save
    
    private func saveToUserDefaults() {
        guard let userDefaults = UserDefaults(suiteName: appGroupId) else { return }
        
        var sharedData: [String: Any] = [:]
        
        if let imagePath = sharedImagePath {
            sharedData["type"] = "image"
            sharedData["data"] = imagePath
        } else if let url = sharedURL {
            sharedData["type"] = "url"
            sharedData["data"] = url
        } else if let text = sharedText {
            sharedData["type"] = "text"
            sharedData["data"] = text
        }
        
        if let folderId = selectedFolderId {
            sharedData["folderId"] = folderId
        }
        
        userDefaults.set(sharedData, forKey: "sharedData")
        userDefaults.synchronize()
    }
    
    // MARK: - Helpers
    
    private func extractURL(from text: String) -> String? {
        let pattern = "https?://[^\\s<>\"{}|\\\\^`\\[\\]]+"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else { return nil }
        let range = NSRange(text.startIndex..., in: text)
        if let match = regex.firstMatch(in: text, options: [], range: range),
           let urlRange = Range(match.range, in: text) {
            return String(text[urlRange])
        }
        return nil
    }
    
    private func saveImageToAppGroup(from sourceURL: URL) -> String? {
        guard let containerURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupId) else { return nil }
        let imagesDir = containerURL.appendingPathComponent("shared_images", isDirectory: true)
        try? FileManager.default.createDirectory(at: imagesDir, withIntermediateDirectories: true)
        let destURL = imagesDir.appendingPathComponent("\(UUID().uuidString).jpg")
        do {
            try FileManager.default.copyItem(at: sourceURL, to: destURL)
            return destURL.path
        } catch { return nil }
    }
    
    private func saveUIImageToAppGroup(image: UIImage) -> String? {
        guard let containerURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupId),
              let data = image.jpegData(compressionQuality: 0.9) else { return nil }
        let imagesDir = containerURL.appendingPathComponent("shared_images", isDirectory: true)
        try? FileManager.default.createDirectory(at: imagesDir, withIntermediateDirectories: true)
        let destURL = imagesDir.appendingPathComponent("\(UUID().uuidString).jpg")
        do {
            try data.write(to: destURL)
            return destURL.path
        } catch { return nil }
    }
    
    private func close() {
        extensionContext?.completeRequest(returningItems: nil, completionHandler: nil)
    }
}

// MARK: - UITableView

extension ShareViewController: UITableViewDelegate, UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return folders.count + 1
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "FolderCell", for: indexPath) as! FolderCell
        if indexPath.row == folders.count {
            cell.configureAsAddButton()
        } else {
            let folder = folders[indexPath.row]
            let name = folder["name"] as? String ?? "폴더"
            let isSelected = (folder["id"] as? String) == selectedFolderId
            cell.configure(name: name, isSelected: isSelected)
        }
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        if indexPath.row == folders.count {
            showAddFolderAlert()
        } else {
            selectFolder(at: indexPath.row)
        }
    }
}

// MARK: - Folder Cell

class FolderCell: UITableViewCell {
    
    private let folderIcon = UIImageView()
    private let nameLabel = UILabel()
    private let checkIcon = UIImageView()
    
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupCell()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupCell() {
        backgroundColor = .clear
        selectionStyle = .none
        
        let container = UIView()
        container.backgroundColor = UIColor(white: 0.17, alpha: 1.0)
        container.layer.cornerRadius = 12
        contentView.addSubview(container)
        container.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            container.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 3),
            container.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -3),
            container.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            container.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
        ])
        
        // 폴더 아이콘
        let iconConfig = UIImage.SymbolConfiguration(pointSize: 20, weight: .medium)
        folderIcon.image = UIImage(systemName: "folder.fill", withConfiguration: iconConfig)
        folderIcon.tintColor = UIColor(white: 0.6, alpha: 1.0)
        folderIcon.contentMode = .scaleAspectFit
        container.addSubview(folderIcon)
        folderIcon.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            folderIcon.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 14),
            folderIcon.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            folderIcon.widthAnchor.constraint(equalToConstant: 24),
            folderIcon.heightAnchor.constraint(equalToConstant: 24),
        ])
        
        // 폴더 이름
        nameLabel.textColor = .white
        nameLabel.font = UIFont.systemFont(ofSize: 16, weight: .medium)
        container.addSubview(nameLabel)
        nameLabel.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            nameLabel.leadingAnchor.constraint(equalTo: folderIcon.trailingAnchor, constant: 12),
            nameLabel.centerYAnchor.constraint(equalTo: container.centerYAnchor),
        ])
        
        // 체크 아이콘
        let checkConfig = UIImage.SymbolConfiguration(pointSize: 16, weight: .medium)
        checkIcon.image = UIImage(systemName: "chevron.right", withConfiguration: checkConfig)
        checkIcon.tintColor = UIColor(white: 0.4, alpha: 1.0)
        checkIcon.contentMode = .scaleAspectFit
        container.addSubview(checkIcon)
        checkIcon.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            checkIcon.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -14),
            checkIcon.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            checkIcon.widthAnchor.constraint(equalToConstant: 16),
            checkIcon.heightAnchor.constraint(equalToConstant: 16),
        ])
    }
    
    func configure(name: String, isSelected: Bool) {
        nameLabel.text = name
        nameLabel.textColor = .white
        folderIcon.image = UIImage(systemName: "folder.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 20, weight: .medium))
        folderIcon.tintColor = UIColor(white: 0.6, alpha: 1.0)
        checkIcon.image = UIImage(systemName: "chevron.right", withConfiguration: UIImage.SymbolConfiguration(pointSize: 16, weight: .medium))
        checkIcon.tintColor = UIColor(white: 0.4, alpha: 1.0)
    }
    
    func configureAsAddButton() {
        nameLabel.text = "새 폴더 만들기"
        nameLabel.textColor = UIColor(red: 0.0, green: 0.56, blue: 1.0, alpha: 1.0)
        folderIcon.image = UIImage(systemName: "plus.circle.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 20, weight: .medium))
        folderIcon.tintColor = UIColor(red: 0.0, green: 0.56, blue: 1.0, alpha: 1.0)
        checkIcon.image = nil
    }
}
