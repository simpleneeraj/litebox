import LiteboxCore

extension ProjectStore {
  func apply(_ fix: PortFix, in id: Project.ID) {
    update(id) { $0.apply(fix) }
    startServices(of: id)
  }

  func downloadAnyway(in id: Project.ID) {
    update(id) { $0.downloadAnyway() }
    startServices(of: id)
  }
}
