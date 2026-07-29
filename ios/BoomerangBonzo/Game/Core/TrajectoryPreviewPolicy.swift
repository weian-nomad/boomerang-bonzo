import CoreGraphics
import Foundation

enum TrajectoryPreviewPolicy {
    static let visibleFraction: CGFloat = 0.60

    /// Returns a polyline clipped to the first 60 percent of its arc length.
    /// The cutoff point is interpolated, so preview length is stable even when
    /// trajectory samples are unevenly spaced.
    static func preview(
        of trajectory: [CGPoint]
    ) -> [CGPoint] {
        guard let first = trajectory.first else { return [] }
        guard trajectory.count > 1 else { return [first] }

        let lengths = zip(trajectory, trajectory.dropFirst()).map {
            hypot($1.x - $0.x, $1.y - $0.y)
        }
        let totalLength = lengths.reduce(0, +)
        guard totalLength > 0 else { return [first] }

        let cutoff = totalLength * visibleFraction
        var traversed: CGFloat = 0
        var result = [first]

        for index in lengths.indices {
            let segmentLength = lengths[index]
            let start = trajectory[index]
            let end = trajectory[index + 1]

            guard segmentLength > 0 else { continue }
            if traversed + segmentLength < cutoff {
                result.append(end)
                traversed += segmentLength
                continue
            }

            let remaining = max(0, cutoff - traversed)
            let progress = min(1, remaining / segmentLength)
            result.append(
                CGPoint(
                    x: start.x + (end.x - start.x) * progress,
                    y: start.y + (end.y - start.y) * progress
                )
            )
            break
        }

        return result
    }
}
