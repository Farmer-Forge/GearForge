export type Json =
  | string
  | number
  | boolean
  | null
  | { [key: string]: Json | undefined }
  | Json[]

export type Database = {
  forge: {
    Tables: {
      collection: {
        Row: {
          collection_type_id: number
          created_at: string
          created_by: string | null
          description: string | null
          household_id: number
          id: number
          is_active: boolean
          name: string
          parent_collection_id: number | null
          updated_at: string
        }
        Insert: {
          collection_type_id: number
          created_at?: string
          created_by?: string | null
          description?: string | null
          household_id?: number
          id?: never
          is_active?: boolean
          name: string
          parent_collection_id?: number | null
          updated_at?: string
        }
        Update: {
          collection_type_id?: number
          created_at?: string
          created_by?: string | null
          description?: string | null
          household_id?: number
          id?: never
          is_active?: boolean
          name?: string
          parent_collection_id?: number | null
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "collection_collection_type_id_fkey"
            columns: ["collection_type_id"]
            isOneToOne: false
            referencedRelation: "collection_type"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "collection_household_id_fkey"
            columns: ["household_id"]
            isOneToOne: false
            referencedRelation: "household"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "collection_parent_collection_id_fkey"
            columns: ["parent_collection_id"]
            isOneToOne: false
            referencedRelation: "collection"
            referencedColumns: ["id"]
          },
        ]
      }
      collection_check: {
        Row: {
          checked_at: string
          checked_by: string | null
          collection_id: number
          item_id: number
        }
        Insert: {
          checked_at?: string
          checked_by?: string | null
          collection_id: number
          item_id: number
        }
        Update: {
          checked_at?: string
          checked_by?: string | null
          collection_id?: number
          item_id?: number
        }
        Relationships: [
          {
            foreignKeyName: "collection_check_collection_id_fkey"
            columns: ["collection_id"]
            isOneToOne: false
            referencedRelation: "collection"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "collection_check_item_id_fkey"
            columns: ["item_id"]
            isOneToOne: false
            referencedRelation: "item"
            referencedColumns: ["id"]
          },
        ]
      }
      collection_member: {
        Row: {
          added_at: string
          added_by: string | null
          child_collection_id: number
          parent_collection_id: number
          sort_order: number
        }
        Insert: {
          added_at?: string
          added_by?: string | null
          child_collection_id: number
          parent_collection_id: number
          sort_order?: number
        }
        Update: {
          added_at?: string
          added_by?: string | null
          child_collection_id?: number
          parent_collection_id?: number
          sort_order?: number
        }
        Relationships: [
          {
            foreignKeyName: "collection_member_child_collection_id_fkey"
            columns: ["child_collection_id"]
            isOneToOne: false
            referencedRelation: "collection"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "collection_member_parent_collection_id_fkey"
            columns: ["parent_collection_id"]
            isOneToOne: false
            referencedRelation: "collection"
            referencedColumns: ["id"]
          },
        ]
      }
      collection_share: {
        Row: {
          collection_id: number
          profile_id: string
          role: string
          shared_at: string
          shared_by: string | null
        }
        Insert: {
          collection_id: number
          profile_id: string
          role: string
          shared_at?: string
          shared_by?: string | null
        }
        Update: {
          collection_id?: number
          profile_id?: string
          role?: string
          shared_at?: string
          shared_by?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "collection_share_collection_id_fkey"
            columns: ["collection_id"]
            isOneToOne: false
            referencedRelation: "collection"
            referencedColumns: ["id"]
          },
        ]
      }
      collection_trait: {
        Row: {
          collection_id: number
          created_at: string
          trait_id: number
          updated_at: string
          value_bool: boolean | null
          value_date: string | null
          value_num: number | null
          value_text: string | null
        }
        Insert: {
          collection_id: number
          created_at?: string
          trait_id: number
          updated_at?: string
          value_bool?: boolean | null
          value_date?: string | null
          value_num?: number | null
          value_text?: string | null
        }
        Update: {
          collection_id?: number
          created_at?: string
          trait_id?: number
          updated_at?: string
          value_bool?: boolean | null
          value_date?: string | null
          value_num?: number | null
          value_text?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "collection_trait_collection_id_fkey"
            columns: ["collection_id"]
            isOneToOne: false
            referencedRelation: "collection"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "collection_trait_trait_id_fkey"
            columns: ["trait_id"]
            isOneToOne: false
            referencedRelation: "trait"
            referencedColumns: ["id"]
          },
        ]
      }
      collection_type: {
        Row: {
          created_at: string
          id: number
          key: string
          name: string
          short_name: string | null
        }
        Insert: {
          created_at?: string
          id?: never
          key: string
          name: string
          short_name?: string | null
        }
        Update: {
          created_at?: string
          id?: never
          key?: string
          name?: string
          short_name?: string | null
        }
        Relationships: []
      }
      household: {
        Row: {
          created_at: string
          created_by: string | null
          id: number
          name: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          created_by?: string | null
          id?: never
          name: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          created_by?: string | null
          id?: never
          name?: string
          updated_at?: string
        }
        Relationships: []
      }
      household_member: {
        Row: {
          household_id: number
          invited_by: string | null
          joined_at: string
          profile_id: string
          role: string
        }
        Insert: {
          household_id: number
          invited_by?: string | null
          joined_at?: string
          profile_id: string
          role?: string
        }
        Update: {
          household_id?: number
          invited_by?: string | null
          joined_at?: string
          profile_id?: string
          role?: string
        }
        Relationships: [
          {
            foreignKeyName: "household_member_household_id_fkey"
            columns: ["household_id"]
            isOneToOne: false
            referencedRelation: "household"
            referencedColumns: ["id"]
          },
        ]
      }
      item: {
        Row: {
          created_at: string
          created_by: string | null
          description: string | null
          household_id: number
          id: number
          is_active: boolean
          name: string
          updated_at: string
          updated_by: string | null
        }
        Insert: {
          created_at?: string
          created_by?: string | null
          description?: string | null
          household_id?: number
          id?: never
          is_active?: boolean
          name: string
          updated_at?: string
          updated_by?: string | null
        }
        Update: {
          created_at?: string
          created_by?: string | null
          description?: string | null
          household_id?: number
          id?: never
          is_active?: boolean
          name?: string
          updated_at?: string
          updated_by?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "item_household_id_fkey"
            columns: ["household_id"]
            isOneToOne: false
            referencedRelation: "household"
            referencedColumns: ["id"]
          },
        ]
      }
      item_collection: {
        Row: {
          added_at: string
          added_by: string | null
          collection_id: number
          item_id: number
          quantity: number
          sort_order: number
        }
        Insert: {
          added_at?: string
          added_by?: string | null
          collection_id: number
          item_id: number
          quantity?: number
          sort_order?: number
        }
        Update: {
          added_at?: string
          added_by?: string | null
          collection_id?: number
          item_id?: number
          quantity?: number
          sort_order?: number
        }
        Relationships: [
          {
            foreignKeyName: "item_collection_collection_id_fkey"
            columns: ["collection_id"]
            isOneToOne: false
            referencedRelation: "collection"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "item_collection_item_id_fkey"
            columns: ["item_id"]
            isOneToOne: false
            referencedRelation: "item"
            referencedColumns: ["id"]
          },
        ]
      }
      item_collection_trait: {
        Row: {
          collection_id: number
          created_at: string
          created_by: string | null
          item_id: number
          trait_id: number
          updated_at: string
          value_bool: boolean | null
          value_date: string | null
          value_num: number | null
          value_text: string | null
        }
        Insert: {
          collection_id: number
          created_at?: string
          created_by?: string | null
          item_id: number
          trait_id: number
          updated_at?: string
          value_bool?: boolean | null
          value_date?: string | null
          value_num?: number | null
          value_text?: string | null
        }
        Update: {
          collection_id?: number
          created_at?: string
          created_by?: string | null
          item_id?: number
          trait_id?: number
          updated_at?: string
          value_bool?: boolean | null
          value_date?: string | null
          value_num?: number | null
          value_text?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "item_collection_trait_item_id_collection_id_fkey"
            columns: ["item_id", "collection_id"]
            isOneToOne: false
            referencedRelation: "item_collection"
            referencedColumns: ["item_id", "collection_id"]
          },
          {
            foreignKeyName: "item_collection_trait_trait_id_fkey"
            columns: ["trait_id"]
            isOneToOne: false
            referencedRelation: "trait"
            referencedColumns: ["id"]
          },
        ]
      }
      item_trait: {
        Row: {
          created_at: string
          created_by: string | null
          item_id: number
          trait_id: number
          updated_at: string
          value_bool: boolean | null
          value_date: string | null
          value_num: number | null
          value_text: string | null
        }
        Insert: {
          created_at?: string
          created_by?: string | null
          item_id: number
          trait_id: number
          updated_at?: string
          value_bool?: boolean | null
          value_date?: string | null
          value_num?: number | null
          value_text?: string | null
        }
        Update: {
          created_at?: string
          created_by?: string | null
          item_id?: number
          trait_id?: number
          updated_at?: string
          value_bool?: boolean | null
          value_date?: string | null
          value_num?: number | null
          value_text?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "item_trait_item_id_fkey"
            columns: ["item_id"]
            isOneToOne: false
            referencedRelation: "item"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "item_trait_trait_id_fkey"
            columns: ["trait_id"]
            isOneToOne: false
            referencedRelation: "trait"
            referencedColumns: ["id"]
          },
        ]
      }
      item_type: {
        Row: {
          created_at: string
          is_primary: boolean
          item_id: number
          type_id: number
        }
        Insert: {
          created_at?: string
          is_primary?: boolean
          item_id: number
          type_id: number
        }
        Update: {
          created_at?: string
          is_primary?: boolean
          item_id?: number
          type_id?: number
        }
        Relationships: [
          {
            foreignKeyName: "item_type_item_id_fkey"
            columns: ["item_id"]
            isOneToOne: false
            referencedRelation: "item"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "item_type_type_id_fkey"
            columns: ["type_id"]
            isOneToOne: false
            referencedRelation: "type"
            referencedColumns: ["id"]
          },
        ]
      }
      profile_setting: {
        Row: {
          created_at: string
          default_household_id: number | null
          profile_id: string
        }
        Insert: {
          created_at?: string
          default_household_id?: number | null
          profile_id: string
        }
        Update: {
          created_at?: string
          default_household_id?: number | null
          profile_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "profile_setting_default_household_id_fkey"
            columns: ["default_household_id"]
            isOneToOne: false
            referencedRelation: "household"
            referencedColumns: ["id"]
          },
        ]
      }
      trait: {
        Row: {
          created_at: string
          data_type: string
          id: number
          key: string
          label: string
          unit: string | null
        }
        Insert: {
          created_at?: string
          data_type: string
          id?: never
          key: string
          label: string
          unit?: string | null
        }
        Update: {
          created_at?: string
          data_type?: string
          id?: never
          key?: string
          label?: string
          unit?: string | null
        }
        Relationships: []
      }
      trait_option: {
        Row: {
          created_at: string
          sort_order: number
          trait_id: number
          value: string
        }
        Insert: {
          created_at?: string
          sort_order?: number
          trait_id: number
          value: string
        }
        Update: {
          created_at?: string
          sort_order?: number
          trait_id?: number
          value?: string
        }
        Relationships: [
          {
            foreignKeyName: "trait_option_trait_id_fkey"
            columns: ["trait_id"]
            isOneToOne: false
            referencedRelation: "trait"
            referencedColumns: ["id"]
          },
        ]
      }
      type: {
        Row: {
          created_at: string
          id: number
          key: string
          name: string
          short_name: string | null
        }
        Insert: {
          created_at?: string
          id?: never
          key: string
          name: string
          short_name?: string | null
        }
        Update: {
          created_at?: string
          id?: never
          key?: string
          name?: string
          short_name?: string | null
        }
        Relationships: []
      }
      type_trait: {
        Row: {
          created_at: string
          is_required: boolean
          sort_order: number
          trait_id: number
          type_id: number
        }
        Insert: {
          created_at?: string
          is_required?: boolean
          sort_order?: number
          trait_id: number
          type_id: number
        }
        Update: {
          created_at?: string
          is_required?: boolean
          sort_order?: number
          trait_id?: number
          type_id?: number
        }
        Relationships: [
          {
            foreignKeyName: "type_trait_trait_id_fkey"
            columns: ["trait_id"]
            isOneToOne: false
            referencedRelation: "trait"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "type_trait_type_id_fkey"
            columns: ["type_id"]
            isOneToOne: false
            referencedRelation: "type"
            referencedColumns: ["id"]
          },
        ]
      }
    }
    Views: {
      [_ in never]: never
    }
    Functions: {
      collection_contents: {
        Args: { p_collection_id: number }
        Returns: {
          checked_at: string
          checked_by: string
          item_id: number
          item_name: string
          path: string
          via_collection_id: number
        }[]
      }
      create_household: { Args: { p_name: string }; Returns: number }
      ensure_profile: { Args: never; Returns: number }
      is_current_user_admin: { Args: never; Returns: boolean }
      set_collection_checked: {
        Args: {
          p_collection_id: number
          p_is_checked: boolean
          p_sub_collection_id: number
        }
        Returns: number
      }
      set_item_checked: {
        Args: {
          p_collection_id: number
          p_is_checked: boolean
          p_item_id: number
        }
        Returns: undefined
      }
    }
    Enums: {
      [_ in never]: never
    }
    CompositeTypes: {
      [_ in never]: never
    }
  }
  gear: {
    Tables: {
      care_task: {
        Row: {
          created_at: string
          created_by: string | null
          household_id: number
          id: number
          instructions: string | null
          interval_days: number | null
          item_id: number | null
          starts_on: string
          title: string
          type_id: number | null
          updated_at: string
        }
        Insert: {
          created_at?: string
          created_by?: string | null
          household_id?: number
          id?: never
          instructions?: string | null
          interval_days?: number | null
          item_id?: number | null
          starts_on?: string
          title: string
          type_id?: number | null
          updated_at?: string
        }
        Update: {
          created_at?: string
          created_by?: string | null
          household_id?: number
          id?: never
          instructions?: string | null
          interval_days?: number | null
          item_id?: number | null
          starts_on?: string
          title?: string
          type_id?: number | null
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "care_task_item_id_fkey"
            columns: ["item_id"]
            isOneToOne: false
            referencedRelation: "care_due"
            referencedColumns: ["item_id"]
          },
        ]
      }
      invite: {
        Row: {
          code: string
          created_at: string
          created_by: string | null
          id: number
          note: string | null
          revoked_at: string | null
          used_at: string | null
          used_by: string | null
        }
        Insert: {
          code: string
          created_at?: string
          created_by?: string | null
          id?: never
          note?: string | null
          revoked_at?: string | null
          used_at?: string | null
          used_by?: string | null
        }
        Update: {
          code?: string
          created_at?: string
          created_by?: string | null
          id?: never
          note?: string | null
          revoked_at?: string | null
          used_at?: string | null
          used_by?: string | null
        }
        Relationships: []
      }
      item_event: {
        Row: {
          care_task_id: number | null
          cost: number | null
          created_at: string
          created_by: string | null
          id: number
          item_id: number
          kind: string
          notes: string | null
          occurred_on: string
          performed_by: string | null
          title: string
          updated_at: string
        }
        Insert: {
          care_task_id?: number | null
          cost?: number | null
          created_at?: string
          created_by?: string | null
          id?: never
          item_id: number
          kind?: string
          notes?: string | null
          occurred_on?: string
          performed_by?: string | null
          title: string
          updated_at?: string
        }
        Update: {
          care_task_id?: number | null
          cost?: number | null
          created_at?: string
          created_by?: string | null
          id?: never
          item_id?: number
          kind?: string
          notes?: string | null
          occurred_on?: string
          performed_by?: string | null
          title?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "item_event_care_task_id_fkey"
            columns: ["care_task_id"]
            isOneToOne: false
            referencedRelation: "care_due"
            referencedColumns: ["care_task_id"]
          },
          {
            foreignKeyName: "item_event_care_task_id_fkey"
            columns: ["care_task_id"]
            isOneToOne: false
            referencedRelation: "care_task"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "item_event_item_id_fkey"
            columns: ["item_id"]
            isOneToOne: false
            referencedRelation: "care_due"
            referencedColumns: ["item_id"]
          },
        ]
      }
      item_need: {
        Row: {
          created_at: string
          item_id: number
        }
        Insert: {
          created_at?: string
          item_id: number
        }
        Update: {
          created_at?: string
          item_id?: number
        }
        Relationships: [
          {
            foreignKeyName: "item_need_item_id_fkey"
            columns: ["item_id"]
            isOneToOne: true
            referencedRelation: "care_due"
            referencedColumns: ["item_id"]
          },
        ]
      }
      item_photo: {
        Row: {
          caption: string | null
          created_at: string
          created_by: string | null
          id: number
          is_main: boolean
          item_id: number
          storage_path: string
        }
        Insert: {
          caption?: string | null
          created_at?: string
          created_by?: string | null
          id?: never
          is_main?: boolean
          item_id: number
          storage_path: string
        }
        Update: {
          caption?: string | null
          created_at?: string
          created_by?: string | null
          id?: never
          is_main?: boolean
          item_id?: number
          storage_path?: string
        }
        Relationships: [
          {
            foreignKeyName: "item_photo_item_id_fkey"
            columns: ["item_id"]
            isOneToOne: false
            referencedRelation: "care_due"
            referencedColumns: ["item_id"]
          },
        ]
      }
      item_source: {
        Row: {
          created_at: string
          is_separate: boolean
          item_id: number
          library_item_id: number
        }
        Insert: {
          created_at?: string
          is_separate?: boolean
          item_id: number
          library_item_id: number
        }
        Update: {
          created_at?: string
          is_separate?: boolean
          item_id?: number
          library_item_id?: number
        }
        Relationships: [
          {
            foreignKeyName: "item_source_item_id_fkey"
            columns: ["item_id"]
            isOneToOne: true
            referencedRelation: "care_due"
            referencedColumns: ["item_id"]
          },
          {
            foreignKeyName: "item_source_library_item_id_fkey"
            columns: ["library_item_id"]
            isOneToOne: false
            referencedRelation: "library_item"
            referencedColumns: ["id"]
          },
        ]
      }
      kit_request: {
        Row: {
          created_at: string
          profile_id: string
          request_id: string
          result: Json
        }
        Insert: {
          created_at?: string
          profile_id?: string
          request_id: string
          result: Json
        }
        Update: {
          created_at?: string
          profile_id?: string
          request_id?: string
          result?: Json
        }
        Relationships: []
      }
      kit_template: {
        Row: {
          created_at: string
          description: string
          group_name: string
          id: number
          is_active: boolean
          is_always_separate: boolean
          key: string
          name: string
          sort_order: number
          updated_at: string
        }
        Insert: {
          created_at?: string
          description: string
          group_name: string
          id?: never
          is_active?: boolean
          is_always_separate?: boolean
          key: string
          name: string
          sort_order?: number
          updated_at?: string
        }
        Update: {
          created_at?: string
          description?: string
          group_name?: string
          id?: never
          is_active?: boolean
          is_always_separate?: boolean
          key?: string
          name?: string
          sort_order?: number
          updated_at?: string
        }
        Relationships: []
      }
      kit_template_entry: {
        Row: {
          created_at: string
          is_worn: boolean
          kit_template_id: number
          library_item_id: number
          quantity: number
          sort_order: number
        }
        Insert: {
          created_at?: string
          is_worn?: boolean
          kit_template_id: number
          library_item_id: number
          quantity?: number
          sort_order?: number
        }
        Update: {
          created_at?: string
          is_worn?: boolean
          kit_template_id?: number
          library_item_id?: number
          quantity?: number
          sort_order?: number
        }
        Relationships: [
          {
            foreignKeyName: "kit_template_entry_kit_template_id_fkey"
            columns: ["kit_template_id"]
            isOneToOne: false
            referencedRelation: "kit_template"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "kit_template_entry_library_item_id_fkey"
            columns: ["library_item_id"]
            isOneToOne: false
            referencedRelation: "library_item"
            referencedColumns: ["id"]
          },
        ]
      }
      kit_template_member: {
        Row: {
          child_kit_template_id: number
          copy_name: string
          created_at: string
          parent_kit_template_id: number
          sort_order: number
        }
        Insert: {
          child_kit_template_id: number
          copy_name: string
          created_at?: string
          parent_kit_template_id: number
          sort_order?: number
        }
        Update: {
          child_kit_template_id?: number
          copy_name?: string
          created_at?: string
          parent_kit_template_id?: number
          sort_order?: number
        }
        Relationships: [
          {
            foreignKeyName: "kit_template_member_child_kit_template_id_fkey"
            columns: ["child_kit_template_id"]
            isOneToOne: false
            referencedRelation: "kit_template"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "kit_template_member_parent_kit_template_id_fkey"
            columns: ["parent_kit_template_id"]
            isOneToOne: false
            referencedRelation: "kit_template"
            referencedColumns: ["id"]
          },
        ]
      }
      library_item: {
        Row: {
          created_at: string
          id: number
          is_active: boolean
          is_consumable: boolean
          key: string
          name: string
          type_id: number
          updated_at: string
          weight_g: number
        }
        Insert: {
          created_at?: string
          id?: never
          is_active?: boolean
          is_consumable?: boolean
          key: string
          name: string
          type_id: number
          updated_at?: string
          weight_g: number
        }
        Update: {
          created_at?: string
          id?: never
          is_active?: boolean
          is_consumable?: boolean
          key?: string
          name?: string
          type_id?: number
          updated_at?: string
          weight_g?: number
        }
        Relationships: []
      }
      profile_setting: {
        Row: {
          created_at: string
          is_suspended: boolean
          profile_id: string
          updated_at: string
          weight_unit: string
        }
        Insert: {
          created_at?: string
          is_suspended?: boolean
          profile_id: string
          updated_at?: string
          weight_unit?: string
        }
        Update: {
          created_at?: string
          is_suspended?: boolean
          profile_id?: string
          updated_at?: string
          weight_unit?: string
        }
        Relationships: []
      }
    }
    Views: {
      care_due: {
        Row: {
          care_task_id: number | null
          interval_days: number | null
          item_id: number | null
          item_is_active: boolean | null
          item_name: string | null
          last_done_on: string | null
          next_due_on: string | null
          title: string | null
          type_id: number | null
        }
        Relationships: []
      }
      logbook: {
        Row: {
          care_task_id: number | null
          cost: number | null
          created_at: string | null
          id: number | null
          item_id: number | null
          item_is_active: boolean | null
          item_name: string | null
          kind: string | null
          notes: string | null
          occurred_on: string | null
          performed_by: string | null
          search_text: string | null
          title: string | null
          type_name: string | null
        }
        Relationships: [
          {
            foreignKeyName: "item_event_care_task_id_fkey"
            columns: ["care_task_id"]
            isOneToOne: false
            referencedRelation: "care_due"
            referencedColumns: ["care_task_id"]
          },
          {
            foreignKeyName: "item_event_care_task_id_fkey"
            columns: ["care_task_id"]
            isOneToOne: false
            referencedRelation: "care_task"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "item_event_item_id_fkey"
            columns: ["item_id"]
            isOneToOne: false
            referencedRelation: "care_due"
            referencedColumns: ["item_id"]
          },
        ]
      }
    }
    Functions: {
      account_photo_files: { Args: { p_profile_id: string }; Returns: string[] }
      admin_add_kit_entry: {
        Args: {
          p_is_worn: boolean
          p_item_key: string
          p_kit_key: string
          p_quantity: number
        }
        Returns: undefined
      }
      admin_add_kit_template: {
        Args: {
          p_description: string
          p_group_name: string
          p_is_always_separate: boolean
          p_name: string
        }
        Returns: string
      }
      admin_add_library_item: {
        Args: {
          p_is_consumable: boolean
          p_name: string
          p_type_key: string
          p_weight_g: number
        }
        Returns: string
      }
      admin_add_type: { Args: { p_name: string }; Returns: string }
      admin_check_start_over: { Args: never; Returns: number }
      admin_create_invite: { Args: { p_note: string }; Returns: string }
      admin_list_invites: {
        Args: never
        Returns: {
          code: string
          created_at: string
          created_by_name: string
          invite_id: number
          note: string
          revoked_at: string
          status: string
          used_at: string
          used_by_email: string
        }[]
      }
      admin_list_library_items: {
        Args: never
        Returns: {
          gear_count: number
          is_active: boolean
          is_consumable: boolean
          key: string
          kit_count: number
          name: string
          type_key: string
          weight_g: number
        }[]
      }
      admin_list_types: {
        Args: never
        Returns: {
          item_count: number
          key: string
          name: string
        }[]
      }
      admin_move_kit_entry: {
        Args: { p_is_up: boolean; p_item_key: string; p_kit_key: string }
        Returns: undefined
      }
      admin_remove_kit_entry: {
        Args: { p_item_key: string; p_kit_key: string }
        Returns: undefined
      }
      admin_rename_type: {
        Args: { p_key: string; p_name: string }
        Returns: undefined
      }
      admin_report: {
        Args: never
        Returns: {
          active_30_day_count: number
          active_7_day_count: number
          admin_count: number
          gear_user_count: number
          invite_pending_count: number
          invite_used_count: number
          item_count: number
          kit_count: number
          suspended_count: number
          trip_count: number
        }[]
      }
      admin_revoke_invite: { Args: { p_invite_id: number }; Returns: undefined }
      admin_set_admin: {
        Args: { p_is_admin: boolean; p_profile_id: string }
        Returns: undefined
      }
      admin_set_kit_template_active: {
        Args: { p_is_active: boolean; p_key: string }
        Returns: undefined
      }
      admin_set_library_item_active: {
        Args: { p_is_active: boolean; p_key: string }
        Returns: undefined
      }
      admin_set_suspended: {
        Args: { p_is_suspended: boolean; p_profile_id: string }
        Returns: undefined
      }
      admin_start_over: { Args: never; Returns: undefined }
      admin_update_kit_entry: {
        Args: {
          p_is_worn: boolean
          p_item_key: string
          p_kit_key: string
          p_quantity: number
        }
        Returns: undefined
      }
      admin_update_kit_template: {
        Args: {
          p_description: string
          p_group_name: string
          p_is_always_separate: boolean
          p_key: string
          p_name: string
        }
        Returns: undefined
      }
      admin_update_library_item: {
        Args: {
          p_is_consumable: boolean
          p_key: string
          p_name: string
          p_type_key: string
          p_weight_g: number
        }
        Returns: undefined
      }
      admin_users: {
        Args: never
        Returns: {
          created_at: string
          display_name: string
          email: string
          is_admin: boolean
          is_suspended: boolean
          item_count: number
          kit_count: number
          last_change_at: string
          last_sign_in_at: string
          profile_id: string
          trip_count: number
        }[]
      }
      admin_waiting_people: {
        Args: never
        Returns: {
          display_name: string
          email: string
          first_opened_at: string
          last_sign_in_at: string
          profile_id: string
          signed_up_at: string
        }[]
      }
      create_kits_from_templates: {
        Args: { p_items: Json; p_kits: Json; p_request_id: string }
        Returns: {
          collection_id: number
          kit_ref: string
          was_already_done: boolean
        }[]
      }
      delete_item_photo: { Args: { p_photo_id: number }; Returns: undefined }
      is_caller_set_up: { Args: never; Returns: boolean }
      is_caller_suspended: { Args: never; Returns: boolean }
      is_photo_path_mine: { Args: { p_path: string }; Returns: boolean }
      list_contents: {
        Args: { p_collection_id: number }
        Returns: {
          checked_at: string
          is_consumable: boolean
          is_needed: boolean
          is_typical_weight: boolean
          is_worn: boolean
          item_id: number
          item_name: string
          line_weight_g: number
          path: string
          quantity: number
          type_key: string
          type_name: string
          via_collection_id: number
          weight_g: number
        }[]
      }
      list_weight: {
        Args: { p_collection_id: number }
        Returns: {
          base_g: number
          checked_count: number
          consumable_g: number
          item_count: number
          needed_count: number
          needed_g: number
          total_g: number
          typical_count: number
          unweighed_count: number
          worn_g: number
        }[]
      }
      lock_item_photos: { Args: { p_item_id: number }; Returns: undefined }
      logbook_entries: {
        Args: { p_query?: string }
        Returns: {
          care_task_id: number | null
          cost: number | null
          created_at: string | null
          id: number | null
          item_id: number | null
          item_is_active: boolean | null
          item_name: string | null
          kind: string | null
          notes: string | null
          occurred_on: string | null
          performed_by: string | null
          search_text: string | null
          title: string | null
          type_name: string | null
        }[]
        SetofOptions: {
          from: "*"
          to: "logbook"
          isOneToOne: false
          isSetofReturn: true
        }
      }
      make_item_photo_main: { Args: { p_photo_id: number }; Returns: undefined }
      redeem_invite: { Args: { p_code: string }; Returns: undefined }
      save_item: {
        Args: {
          p_item_id?: number
          p_name: string
          p_other_type_keys?: string[]
          p_type_key: string
          p_values?: Json
        }
        Returns: number
      }
      save_item_with_location: {
        Args: {
          p_item_id?: number
          p_library_item?: string
          p_location_id: number
          p_name: string
          p_other_type_keys?: string[]
          p_type_key: string
          p_values: Json
        }
        Returns: number
      }
      save_location: {
        Args: { p_location_id?: number; p_name: string; p_parent_id?: number }
        Returns: number
      }
    }
    Enums: {
      [_ in never]: never
    }
    CompositeTypes: {
      [_ in never]: never
    }
  }
  public: {
    Tables: {
      profile: {
        Row: {
          avatar_url: string | null
          created_at: string
          display_name: string | null
          id: string
          is_admin: boolean
          updated_at: string
        }
        Insert: {
          avatar_url?: string | null
          created_at?: string
          display_name?: string | null
          id: string
          is_admin?: boolean
          updated_at?: string
        }
        Update: {
          avatar_url?: string | null
          created_at?: string
          display_name?: string | null
          id?: string
          is_admin?: boolean
          updated_at?: string
        }
        Relationships: []
      }
    }
    Views: {
      [_ in never]: never
    }
    Functions: {
      [_ in never]: never
    }
    Enums: {
      [_ in never]: never
    }
    CompositeTypes: {
      [_ in never]: never
    }
  }
}

type DatabaseWithoutInternals = Omit<Database, "__InternalSupabase">

type DefaultSchema = DatabaseWithoutInternals[Extract<keyof Database, "public">]

export type Tables<
  DefaultSchemaTableNameOrOptions extends
    | keyof (DefaultSchema["Tables"] & DefaultSchema["Views"])
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
        DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
      DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])[TableName] extends {
      Row: infer R
    }
    ? R
    : never
  : DefaultSchemaTableNameOrOptions extends keyof (DefaultSchema["Tables"] &
        DefaultSchema["Views"])
    ? (DefaultSchema["Tables"] &
        DefaultSchema["Views"])[DefaultSchemaTableNameOrOptions] extends {
        Row: infer R
      }
      ? R
      : never
    : never

export type TablesInsert<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Insert: infer I
    }
    ? I
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
    ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
        Insert: infer I
      }
      ? I
      : never
    : never

export type TablesUpdate<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Update: infer U
    }
    ? U
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
    ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
        Update: infer U
      }
      ? U
      : never
    : never

export type Enums<
  DefaultSchemaEnumNameOrOptions extends
    | keyof DefaultSchema["Enums"]
    | { schema: keyof DatabaseWithoutInternals },
  EnumName extends (DefaultSchemaEnumNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"]
    : never) = never,
> = DefaultSchemaEnumNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"][EnumName]
  : DefaultSchemaEnumNameOrOptions extends keyof DefaultSchema["Enums"]
    ? DefaultSchema["Enums"][DefaultSchemaEnumNameOrOptions]
    : never

export type CompositeTypes<
  PublicCompositeTypeNameOrOptions extends
    | keyof DefaultSchema["CompositeTypes"]
    | { schema: keyof DatabaseWithoutInternals },
  CompositeTypeName extends (PublicCompositeTypeNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"]
    : never) = never,
> = PublicCompositeTypeNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"][CompositeTypeName]
  : PublicCompositeTypeNameOrOptions extends keyof DefaultSchema["CompositeTypes"]
    ? DefaultSchema["CompositeTypes"][PublicCompositeTypeNameOrOptions]
    : never

export const Constants = {
  forge: {
    Enums: {},
  },
  gear: {
    Enums: {},
  },
  public: {
    Enums: {},
  },
} as const

