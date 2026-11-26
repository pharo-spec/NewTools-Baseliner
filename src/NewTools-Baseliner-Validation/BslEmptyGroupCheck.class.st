"
I report a group that includes nothing (warning `#emptyGroup`): loading it loads nothing, which is rarely what was meant.

I do not report unused groups: groups such as `Tests` are loaded from outside the baseline, so a group no other declaration names is normal.

See `BslCheck` for how checks are run.

"
Class {
	#name : 'BslEmptyGroupCheck',
	#superclass : 'BslCheck',
	#category : 'NewTools-Baseliner-Validation-Checks',
	#package : 'NewTools-Baseliner-Validation',
	#tag : 'Checks'
}

{ #category : 'checking' }
BslEmptyGroupCheck >> check: aValidationContext [
	"A group that includes nothing: loading it loads nothing, which is rarely what was meant"

	aValidationContext loadableSpecs select: [ :spec | spec isGroupSpec and: [ spec includes isEmpty ] ] thenDo: [ :group |
		aValidationContext add:
			(BslFinding warningKind: #emptyGroup subject: group name text: ('The group ''{1}'' includes nothing' format: { group name })) ]
]
