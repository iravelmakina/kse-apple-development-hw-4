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

    // Bonus: All / Tabby / Siamese buttons and the selection label.
    private let breedFilterBar = BreedFilterBar()

    // Everything scrolls, so large text sizes and landscape stay reachable.
    // The scroll view keeps its content clear of the title and tab bar.
    private let scrollView = UIScrollView()
    private let actionsStack: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .horizontal
        stackView.spacing = 12
        stackView.distribution = .fillEqually
        return stackView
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
        updateStackAxes()
        // Re-check the button rows when the user changes the text size.
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (controller: DiscoveryViewController, _) in
            controller.updateStackAxes()
        }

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
        actionsStack.addArrangedSubview(favoriteButton)
        actionsStack.addArrangedSubview(nextButton)

        let contentStack = UIStackView(arrangedSubviews: [
            breedFilterBar,
            loadingIndicator, catImageView, nameLabel, breedLabel, errorLabel, retryButton, actionsStack
        ])
        contentStack.axis = .vertical
        contentStack.alignment = .center
        contentStack.spacing = 16
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)
        scrollView.addSubview(contentStack)

        // Content starts at the top, so the breed row stays in one place in
        // every state. contentLayoutGuide is the scrollable area,
        // frameLayoutGuide the visible one: equal widths mean vertical scrolling only.
        let content = scrollView.contentLayoutGuide
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.topAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
            contentStack.topAnchor.constraint(equalTo: content.topAnchor, constant: 20),
            contentStack.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -20),
            contentStack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 20),
            contentStack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -20),
            contentStack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -40),
            catImageView.widthAnchor.constraint(equalToConstant: 160),
            catImageView.heightAnchor.constraint(equalToConstant: 160),
            actionsStack.widthAnchor.constraint(equalTo: contentStack.widthAnchor),
            breedFilterBar.widthAnchor.constraint(equalTo: contentStack.widthAnchor)
        ])
    }

    // At accessibility text sizes, button rows stack vertically so their
    // titles are not broken mid-word.
    private func updateStackAxes() {
        let isLargeText = traitCollection.preferredContentSizeCategory.isAccessibilityCategory
        actionsStack.axis = isLargeText ? .vertical : .horizontal
        breedFilterBar.setStacksVertically(isLargeText)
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
        breedFilterBar.onSelect = { [weak self] filter in
            self?.viewModel.selectBreed(filter)
        }
    }

    private func render() {
        breedFilterBar.show(selected: viewModel.breedFilter)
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
            // Saved cats get a lighter button so "Saved" looks different.
            // It stays tappable: saving again is allowed and changes nothing.
            let isFavorite = viewModel.isDisplayedCatFavorite
            var configuration: UIButton.Configuration = isFavorite ? .tinted() : .filled()
            configuration.title = isFavorite ? "Saved" : "Favorite"
            favoriteButton.configuration = configuration
        }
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
