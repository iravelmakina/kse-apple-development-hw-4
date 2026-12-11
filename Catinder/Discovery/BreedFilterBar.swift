import UIKit

// Bonus: the breed filter row on the discovery screen. Three buttons
// (`breed.all`, `breed.tabby`, `breed.siamese`) and a label whose accessibility
// value is the active filter (`breed.selection`). The bar only displays; the
// view controller passes taps on to the view model through `onSelect`.
final class BreedFilterBar: UIView {
    var onSelect: ((BreedFilter) -> Void)?

    private var buttons: [BreedFilter: UIButton] = [:]

    private let buttonStack: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .horizontal
        stackView.spacing = 8
        stackView.distribution = .fillEqually
        return stackView
    }()

    private let selectionLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .footnote)
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 0
        label.textAlignment = .center
        label.textColor = .secondaryLabel
        label.accessibilityIdentifier = "breed.selection"
        // VoiceOver reads "Breed filter, tabby" instead of the text twice.
        label.accessibilityLabel = "Breed filter"
        return label
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        for filter in BreedFilter.allCases {
            let button = UIButton(configuration: .gray())
            button.accessibilityIdentifier = "breed.\(filter.rawValue)"
            button.addAction(UIAction { [weak self] _ in
                self?.onSelect?(filter)
            }, for: .touchUpInside)
            buttons[filter] = button
            buttonStack.addArrangedSubview(button)
        }

        let stackView = UIStackView(arrangedSubviews: [buttonStack, selectionLabel])
        stackView.axis = .vertical
        stackView.spacing = 8
        stackView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stackView)
        NSLayoutConstraint.activate([
            stackView.topAnchor.constraint(equalTo: topAnchor),
            stackView.bottomAnchor.constraint(equalTo: bottomAnchor),
            stackView.leadingAnchor.constraint(equalTo: leadingAnchor),
            stackView.trailingAnchor.constraint(equalTo: trailingAnchor)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // The selected filter's button is filled, the others are gray.
    func show(selected active: BreedFilter) {
        for (filter, button) in buttons {
            let isActive = filter == active
            var configuration: UIButton.Configuration = isActive ? .filled() : .gray()
            configuration.title = filter.title
            button.configuration = configuration
            button.isSelected = isActive
        }
        selectionLabel.text = "Showing: \(active.title)"
        selectionLabel.accessibilityValue = active.rawValue
    }

    // At accessibility text sizes three buttons do not fit side by side.
    func setStacksVertically(_ vertical: Bool) {
        buttonStack.axis = vertical ? .vertical : .horizontal
    }
}
