require 'rails_helper'

RSpec.describe WordPart, type: :model do
  it { is_expected.to belong_to(:phonics_level) }

  it { is_expected.to validate_presence_of(:label) }

  it { is_expected.to have_many(:study_session_reviews).dependent(:destroy) }

  it "has a database constraint on the status" do
    word_part = WordPart.create!(label: "cat", phonics_level: PhonicsLevel.create!(level_number: 1))

    expect { word_part.update_column(:status, "needs_practice") }
      .to raise_error(ActiveRecord::StatementInvalid, /word_parts_status_valid/)
  end

  it "has a database constraint that label is present" do
    word_part = WordPart.create!(label: "cat", phonics_level: PhonicsLevel.create!(level_number: 1))

    expect { word_part.update_column(:label, nil) }.to raise_error(ActiveRecord::NotNullViolation)
  end
end
