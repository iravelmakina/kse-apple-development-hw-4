import UIKit

// Favorites screen: the saved cats top to bottom in the order they were saved,
// or an empty-state message.
final class FavoritesViewController: UIViewController {
    private let viewModel: FavoritesViewModel

    private let tableView: UITableView = {
        let tableView = UITableView()
        tableView.register(FavoriteCell.self, forCellReuseIdentifier: FavoriteCell.reuseIdentifier)
        tableView.translatesAutoresizingMaskIntoConstraints = false
        return tableView
    }()

    private let emptyLabel: UILabel = {
        let label = UILabel()
        label.text = "No favorites yet. Tap Favorite on a cat to save it."
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 0
        label.textAlignment = .center
        label.textColor = .secondaryLabel
        label.accessibilityIdentifier = "favorites.empty"
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    init(viewModel: FavoritesViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        view.addSubview(tableView)
        view.addSubview(emptyLabel)

        let guide = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            emptyLabel.centerYAnchor.constraint(equalTo: guide.centerYAnchor),
            emptyLabel.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: 20),
            emptyLabel.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -20)
        ])

        tableView.dataSource = self
        viewModel.onChange = { [weak self] in
            self?.render()
        }
    }

    // Favorites are added on the discovery tab, so reload every time this
    // tab comes on screen.
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        render()
    }

    private func render() {
        emptyLabel.isHidden = !viewModel.isEmpty
        tableView.isHidden = viewModel.isEmpty
        tableView.reloadData()
    }
}

extension FavoritesViewController: UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        viewModel.favorites.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(
            withIdentifier: FavoriteCell.reuseIdentifier,
            for: indexPath
        ) as? FavoriteCell else {
            // Only FavoriteCell is registered, so this cannot happen; stop in debug
            // builds if it ever does, instead of silently showing an empty row.
            assertionFailure("Expected a FavoriteCell")
            return UITableViewCell()
        }
        let cat = viewModel.favorites[indexPath.row]
        cell.configure(with: cat)
        // Remove by id, not by row: the row number can change.
        cell.onRemove = { [weak self] in
            self?.viewModel.remove(id: cat.id)
        }
        return cell
    }
}
