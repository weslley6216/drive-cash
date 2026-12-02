module Records
  module Details
    def self.for(record)
      target = record.try(:refueling) || record
      const_get(target.class.name, false).new(target)
    end
  end
end
