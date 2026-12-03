module Ai
  module Tools
    module UpdateMaintenance
      def self.declaration
        {
          name:        'update_maintenance',
          description: 'Registra que o motorista realizou uma manutenção no veículo.',
          parameters:  {
            type:       'OBJECT',
            properties: {
              name:    { type: 'STRING', description: 'Nome exato de uma das manutenções cadastradas no veículo (lista no prompt do sistema)' },
              done_km: { type: 'INTEGER', description: 'Km em que foi feita (padrão: odômetro atual do veículo)' }
            },
            required:   ['name']
          }
        }
      end
    end
  end
end
