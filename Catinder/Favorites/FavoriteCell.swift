import UIKit

// One saved cat: icon, name, breed and a Remove button.
// The name label carries `favorite.<id>` (value = id); the button carries
// `favorite.remove.<id>`. The cell is left as a container (it is not made an
// accessibility element), so XCUITest can reach both of them.
final class FavoriteCell: UITableViewCell {
    static let reuseIdentifier = "FavoriteCell"

    // Set by the view controller; called when Remove is tapped.
    var onRemove: (() -> Void)?

    private let iconView: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFit
        imageView.tintColor = .systemOrange
        imageView.isAccessibilityElement = false
        imageView.translatesAutoresizingMaskIntoConstraints = false
        return imageView
    }()

    private let nameLabel = FavoriteCell.makeLabel(textStyle: .headline)
    private let breedLabel: UILabel = {
        let label = FavoriteCell.makeLabel(textStyle: .subheadline)
        label.textColor = .secondaryLabel
        return label
    }()

    private let removeButton: UIButton = {
        var configuration = UIButton.Configuration.bordered()
        configuration.title = "Remove"
        return UIButton(configuration: configuration)
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none
        setupLayout()
        removeButton.addAction(UIAction { [weak self] _ in
            self?.onRemove?()
        }, for: .touchUpInside)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(with cat: Cat) {
        iconView.image = UIImage(systemName: cat.imageName)
        nameLabel.text = cat.id.capitalized
        nameLabel.accessibilityIdentifier = "favorite.\(cat.id)"
        nameLabel.accessibilityValue = cat.id
        breedLabel.text = cat.breedName
        removeButton.accessibilityIdentifier = "favorite.remove.\(cat.id)"
        removeButton.accessibilityLabel = "Remove \(cat.id.capitalized) from favorites"
    }

    // Cells are reused for other rows: clear everything the previous row set.
    override func prepareForReuse() {
        super.prepareForReuse()
        onRemove = nil
        iconView.image = nil
        nameLabel.text = nil
        nameLabel.accessibilityIdentifier = nil
        nameLabel.accessibilityValue = nil
        breedLabel.text = nil
        removeButton.accessibilityIdentifier = nil
        removeButton.accessibilityLabel = nil
    }

    private func setupLayout() {
        let textStack = UIStackView(arrangedSubviews: [nameLabel, breedLabel])
        textStack.axis = .vertical
        textStack.spacing = 2

        let rowStack = UIStackView(arrangedSubviews: [iconView, textStack, removeButton])
        rowStack.axis = .horizontal
        rowStack.alignment = .center
        rowStack.spacing = 12
        rowStack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(rowStack)

        // The button keeps its size; the text takes the remaining width.
        removeButton.setContentHuggingPriority(.required, for: .horizontal)
        removeButton.setContentCompressionResistancePriority(.required, for: .horizontal)

        let margins = contentView.layoutMarginsGuide
        NSLayoutConstraint.activate([
            rowStack.topAnchor.constraint(equalTo: margins.topAnchor),
            rowStack.bottomAnchor.constraint(equalTo: margins.bottomAnchor),
            rowStack.leadingAnchor.constraint(equalTo: margins.leadingAnchor),
            rowStack.trailingAnchor.constraint(equalTo: margins.trailingAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 40),
            iconView.heightAnchor.constraint(equalToConstant: 40)
        ])
    }

    private static func makeLabel(textStyle: UIFont.TextStyle) -> UILabel {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: textStyle)
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 0
        return label
    }
}
