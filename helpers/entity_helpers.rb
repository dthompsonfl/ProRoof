# entity_helpers.rb - Entity validation and grouping utilities
module ProRoof
  module EntityHelpers

    # Safely erase entity if still valid
    def self.safe_erase(entity)
      entity.erase! if entity && entity.valid?
    end

    # Collect all valid entities of a given class from an entities collection
    def self.collect_of_class(entities, klass)
      result = []
      entities.each do |e|
        result << e if e.valid? && e.is_a?(klass)
      end
      result
    end

    # Remove coplanar edges from entities
    def self.remove_coplanar_edges(entities)
      edges = collect_of_class(entities, Sketchup::Edge)
      edges.each do |edge|
        next unless edge.valid?
        next unless edge.faces.length == 2
        next unless edge.faces[0].normal.parallel?(edge.faces[1].normal)
        edge.erase!
      end
    end

    # Remove orphan edges (no attached faces)
    def self.remove_orphan_edges(entities)
      edges = collect_of_class(entities, Sketchup::Edge)
      edges.each do |edge|
        next unless edge.valid?
        edge.erase! if edge.faces.empty?
      end
    end

    # Ensure all faces point upward
    def self.normalize_face_normals(entities)
      faces = collect_of_class(entities, Sketchup::Face)
      faces.each do |face|
        next unless face.valid?
        face.reverse! if face.normal.z < 0
      end
    end

    # Run full cleanup on entities
    def self.cleanup(entities)
      3.times do
        remove_coplanar_edges(entities)
        remove_orphan_edges(entities)
      end
      normalize_face_normals(entities)
    end

  end
end
