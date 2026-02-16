require 'sketchup.rb'

module RendreIdentiques
  
  def self.executer_transformation
    model = Sketchup.active_model
    selection = model.selection
    components = selection.grep(Sketchup::ComponentInstance)

    if components.length < 2
      UI.messagebox("Erreur : Sélectionnez au moins deux composants différents.")
      return
    end

    definitions = components.map(&:definition).uniq
    
    if definitions.length < 2
      UI.messagebox("Tous les composants sélectionnés partagent déjà la même définition.")
      return
    end

    choices = definitions.map { |d| d.name.empty? ? "[Sans nom]" : d.name }
    input = UI.inputbox(["Définition à appliquer :"], [choices[0]], [choices.join("|")], "Rendre Identiques")
    return unless input
    
    selected_name = input[0]
    target_definition = definitions[choices.index(selected_name)]
    
    # --- Identification de l'instance "Modèle" pour copier ses attributs ---
    # On prend la première instance trouvée qui possède déjà la définition cible
    model_instance = components.find { |c| c.definition == target_definition }

    model.start_operation("Rendre identiques (complet)", true)
    
    begin
      components.each do |comp|
        next if comp == model_instance # On ne modifie pas le modèle lui-même
        
        # 1. Changement de la définition
        comp.definition = target_definition
        
        # 2. Synchronisation des propriétés d'instance
        if model_instance
          comp.layer = model_instance.layer
          comp.material = model_instance.material
          comp.visible = model_instance.visible?
          comp.casts_shadows = model_instance.casts_shadows?
          comp.receives_shadows = model_instance.receives_shadows?
        end
      end
      
      model.commit_operation
      puts "Rendre Identiques : #{components.length} instances synchronisées."
      
    rescue => e
      model.abort_operation
      UI.messagebox("Une erreur est survenue : #{e.message}")
    end
  end

  # --- Enregistrement de l'Interface ---
  unless file_loaded?(__FILE__)
    menu_extensions = UI.menu("Plugins")
    menu_extensions.add_item("Rendre Identiques (Full Sync)") { self.executer_transformation }

    UI.add_context_menu_handler do |context_menu|
      selection = Sketchup.active_model.selection
      components = selection.grep(Sketchup::ComponentInstance)
      
      if components.length >= 2
        context_menu.add_separator
        context_menu.add_item("Rendre identiques (Full Sync)") { self.executer_transformation }
      end
    end
    file_loaded(__FILE__)
  end

end