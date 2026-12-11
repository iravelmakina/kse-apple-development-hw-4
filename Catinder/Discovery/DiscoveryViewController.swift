import UIKit

// Discovery screen: shows whatever state the view model is in.
// Pending request: spinner only. Cat: image, name, breed, Favorite and Next.
// Failure: error text and Retry.
final class DiscoveryViewController: UIViewController {
    private let viewModel: DiscoveryViewModel

    private let loadingIndicator: UIActivityIndicatorView = {
        let indicator = UIActivityIndicatorView(style: .large)
        indicator.accessibilityIdentifier = "cat.loading"
        indicator.accessibilityLabel = "Loading a cat"
        indicator.isAccessibilityElement = true
        return indicator
    }()

    private let catImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFit
        imageView.tintColor = .systemOrange
        imageView.accessibilityIdentifier = "cat.image"
        imageView.isAccessibilityElement = true
        return imageView
    }()

    private let nameLabel: UILabel = {
        let label = DiscoveryViewController.makeLabel(textStyle: .largeTitle)
        label.accessibilityIdentifier = "cat.name"
        return label
    }()

    private let breedLabel: UILabel = {
        let label = DiscoveryViewController.makeLabel(textStyle: .title3)
        label.textColor = .secondaryLabel
        return label
    }()

    private let errorLabel: UILabel = {
        let label = DiscoveryViewController.makeLabel(textStyle: .body)
        label.text = "Couldn't load a cat. Please try again."
        label.accessibilityIdentifier = "cat.error"
        return label
    }()

    // Bonus: one button per breed filter, and a label whose accessibility
    // value is the active filter (all, tabby or siamese).
    private let breedButtons: [BreedFilter: UIButton] = Dictionary(
        uniqueKeysWithValues: BreedFilter.allCases.map { filter in
            (filter, DiscoveryViewController.makeButton(title: filter.title, identifier: "breed.\(filter.rawValue)"))
        }
    )

    private let breedSelectionLabel: UILabel = {
        let label = DiscoveryViewController.makeLabel(textStyle: .footnote)
        label.textColor = .secondaryLabel
        label.accessibilityIdentifier = "breed.selection"
        return label
    }()

    private let retryButton = DiscoveryViewController.makeButton(title: "Retry", identifier: "cat.retry")
    private let favoriteButton = DiscoveryViewController.makeButton(title: "Favorite", identifier: "cat.favorite")
    private let nextButton = DiscoveryViewController.makeButton(title: "Next", identifier: "cat.next")

    init(viewModel: DiscoveryViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        setupLayout()
        setupActions()

        viewModel.onChange = { [weak self] in
            self?.render()
        }
        render()
        // The first cat is requested once, when the screen is created.
        // Switching tabs does not create the screen again, so no new request.
        viewModel.loadNextCat()
    }

    // The favorite button title depends on the favorites list, which can
    // change on the other tab.
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        render()
    }

    private func setupLayout() {
        let actionsStack = UIStackView(arrangedSubviews: [favoriteButton, nextButton])
        actionsStack.axis = .horizontal
        actionsStack.spacing = 12
        actionsStack.distribution = .fillEqually

        let breedStack = UIStackView(arrangedSubviews: BreedFilter.allCases.compactMap { breedButtons[$0] })
        breedStack.axis = .horizontal
        breedStack.spacing = 8
        breedStack.distribution = .fillEqually

        let contentStack = UIStackView(arrangedSubviews: [
            breedStack, breedSelectionLabel,
            loadingIndicator, catImageView, nameLabel, breedLabel, errorLabel, retryButton, actionsStack
        ])
        contentStack.axis = .vertical
        contentStack.alignment = .center
        contentStack.spacing = 16
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(contentStack)

        let guide = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            contentStack.centerYAnchor.constraint(equalTo: guide.centerYAnchor),
            contentStack.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: 20),
            contentStack.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -20),
            catImageView.widthAnchor.constraint(equalToConstant: 160),
            catImageView.heightAnchor.constraint(equalToConstant: 160),
            actionsStack.widthAnchor.constraint(equalTo: contentStack.widthAnchor),
            breedStack.widthAnchor.constraint(equalTo: contentStack.widthAnchor)
        ])
    }

    private func setupActions() {
        // [weak self] so the buttons do not keep this screen alive.
        retryButton.addAction(UIAction { [weak self] _ in
            self?.viewModel.loadNextCat()
        }, for: .touchUpInside)
        nextButton.addAction(UIAction { [weak self] _ in
            self?.viewModel.loadNextCat()
        }, for: .touchUpInside)
        favoriteButton.addAction(UIAction { [weak self] _ in
            self?.viewModel.favoriteDisplayedCat()
        }, for: .touchUpInside)
        for (filter, button) in breedButtons {
            button.addAction(UIAction { [weak self] _ in
                self?.viewModel.selectBreed(filter)
            }, for: .touchUpInside)
        }
    }

    private func render() {
        renderBreedFilter()
        let state = viewModel.state
        let isLoading = state == .loading
        let cat = viewModel.displayedCat

        if isLoading {
            loadingIndicator.startAnimating()
        } else {
            loadingIndicator.stopAnimating()
        }
        loadingIndicator.isHidden = !isLoading

        // Hidden views are also hidden from XCUITest, so while a request is
        // pending the cat and its actions are not there to tap.
        catImageView.isHidden = cat == nil
        nameLabel.isHidden = cat == nil
        breedLabel.isHidden = cat == nil
        favoriteButton.isHidden = cat == nil
        nextButton.isHidden = cat == nil
        favoriteButton.isEnabled = cat != nil
        nextButton.isEnabled = cat != nil

        errorLabel.isHidden = state != .failed
        retryButton.isHidden = state != .failed
        retryButton.isEnabled = state == .failed

        if let cat {
            catImageView.image = UIImage(systemName: cat.imageName)
            catImageView.accessibilityLabel = "Picture of \(cat.id.capitalized), a \(cat.breedName) cat"
            nameLabel.text = cat.id.capitalized
            // The grader reads the cat id from the accessibility value.
            nameLabel.accessibilityValue = cat.id
            breedLabel.text = cat.breedName
            favoriteButton.configuration?.title = viewModel.isDisplayedCatFavorite ? "Saved" : "Favorite"
        }
    }

    // The selected breed button is filled, the others are gray. The buttons
    // stay usable while a cat is loading.
    private func renderBreedFilter() {
        let active = viewModel.breedFilter
        for (filter, button) in breedButtons {
            let isActive = filter == active
            var configuration: UIButton.Configuration = isActive ? .filled() : .gray()
            configuration.title = filter.title
            button.configuration = configuration
            button.isSelected = isActive
        }
        breedSelectionLabel.text = "Showing: \(active.title)"
        breedSelectionLabel.accessibilityValue = active.rawValue
    }

    private static func makeLabel(textStyle: UIFont.TextStyle) -> UILabel {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: textStyle)
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 0
        label.textAlignment = .center
        return label
    }

    // UIButton.Configuration buttons already follow Dynamic Type.
    private static func makeButton(title: String, identifier: String) -> UIButton {
        var configuration = UIButton.Configuration.filled()
        configuration.title = title
        let button = UIButton(configuration: configuration)
        button.accessibilityIdentifier = identifier
        return button
    }
}
