import SwiftUI

struct MissionDetailView: View {
    let container: AppContainer
    @State private var viewModel: MissionDetailViewModel

    init(container: AppContainer, mission: Mission) {
        self.container = container
        _viewModel = State(initialValue: MissionDetailViewModel(mission: mission,
                                                                container: container))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                header

                SectionContainer(title: "Images", state: viewModel.images) { media in
                    MediaStrip(items: Array(media.prefix(15)))
                }

                SectionContainer(title: "Videos", state: viewModel.videos) { media in
                    MediaStrip(items: Array(media.prefix(10)))
                }

                if !viewModel.mission.crew.isEmpty {
                    crewSection
                }

                if !viewModel.mission.timeline.isEmpty {
                    timelineSection
                }

                SectionContainer(title: "Article", state: viewModel.article) { summary in
                    Text(summary.extract)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal)
                }

                if !viewModel.relatedMissions.isEmpty {
                    relatedSection
                }
            }
            .padding(.vertical)
        }
        .navigationTitle(viewModel.mission.name)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { await viewModel.toggleFavorite() }
                } label: {
                    Image(systemName: viewModel.isFavorite ? "heart.fill" : "heart")
                }
            }
        }
        .task {
            await viewModel.load()
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Label(viewModel.mission.program, systemImage: "flag.fill")
                if let launched = viewModel.mission.launched {
                    Label(launched, systemImage: "calendar")
                }
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)

            Text(viewModel.mission.summary)
                .font(.callout)
        }
        .padding(.horizontal)
    }

    private var crewSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Astronauts")
                .font(.title3.bold())
                .padding(.horizontal)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(viewModel.mission.crew) { astronaut in
                        VStack(spacing: 6) {
                            Image(systemName: "person.crop.circle.fill")
                                .font(.system(size: 40))
                                .foregroundStyle(.indigo)
                            Text(astronaut.name)
                                .font(.caption.weight(.semibold))
                            Text(astronaut.role)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        .frame(width: 140)
                        .padding(.vertical, 14)
                        .background(.fill.tertiary, in: RoundedRectangle(cornerRadius: 12))
                    }
                }
                .padding(.horizontal)
            }
        }
    }

    private var timelineSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Timeline")
                .font(.title3.bold())
                .padding(.horizontal)
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(viewModel.mission.timeline.enumerated()), id: \.element.id) { index, event in
                    HStack(alignment: .top, spacing: 12) {
                        VStack(spacing: 0) {
                            Circle()
                                .fill(.indigo)
                                .frame(width: 10, height: 10)
                            if index < viewModel.mission.timeline.count - 1 {
                                Rectangle()
                                    .fill(.indigo.opacity(0.35))
                                    .frame(width: 2)
                            }
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(event.date)
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Text(event.title)
                                .font(.subheadline.weight(.semibold))
                            Text(event.detail)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .padding(.bottom, 16)
                        }
                        Spacer()
                    }
                }
            }
            .padding(.horizontal)
        }
    }

    private var relatedSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Related Missions")
                .font(.title3.bold())
                .padding(.horizontal)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(viewModel.relatedMissions) { related in
                        NavigationLink(value: AppRoute.mission(related)) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(related.name)
                                    .font(.subheadline.weight(.bold))
                                Text(related.program)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(width: 150, alignment: .leading)
                            .padding(12)
                            .background(.indigo.opacity(0.2),
                                        in: RoundedRectangle(cornerRadius: 12))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal)
            }
        }
    }
}
