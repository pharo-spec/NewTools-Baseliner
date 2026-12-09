"
I am one problem found in a baseline by the validator: an error, a warning or an info, with a kind for code (`#undeclaredName`) and a text for people.

I follow the protocol of `MetacelloResolutionFinding` (`severity`, `kind`, `text`, `isError`, `isWarning`, `isInfo`), so the same reports can show both. I add the `subject` I am about (a package, group or project name), the profiles I was found under, the `location` of the code I am about, and the `fixes` that would solve me.

## Examples

```
BslFinding instanceUndeclaredName
```

## Design Rationale

- A problem found under several profiles is one finding with several profiles, not one finding per profile: `BslValidationReport>>add:` merges them with `isSameProblemAs:`.
- My kind is a symbol so that tests and tools can select findings without parsing texts.

## Usage

The checks create me (`errorKind:subject:text:`, `warningKind:subject:text:`, `infoKind:subject:text:`) and add me to a `BslValidationContext`, which sets my profile and, when I have none, my location. A `BslValidationReport` keeps me. I am mutable only while the validation runs: profiles and fixes are added, then I am read.

"
Class {
	#name : 'BslFinding',
	#superclass : 'Object',
	#instVars : [
		'severity',
		'kind',
		'subject',
		'text',
		'location',
		'profiles',
		'fixes',
		'explanation'
	],
	#category : 'NewTools-Baseliner-Validation-Findings',
	#package : 'NewTools-Baseliner-Validation',
	#tag : 'Findings'
}

{ #category : 'instance creation' }
BslFinding class >> errorKind: aSymbol subject: aString text: aText [
	"A problem that makes the baseline wrong: it cannot load as it says"

	^ self new
		  setSeverity: #error
		  kind: aSymbol
		  subject: aString
		  text: aText;
		  yourself
]

{ #category : 'instance creation' }
BslFinding class >> infoKind: aSymbol subject: aString text: aText [
	"Something worth knowing, that changes nothing"

	^ self new
		  setSeverity: #info
		  kind: aSymbol
		  subject: aString
		  text: aText;
		  yourself
]

{ #category : 'instances' }
BslFinding class >> instanceUndeclaredName [

	<sampleInstance>
	^ (self
		   errorKind: #undeclaredName
		   subject: 'Demo-Core'
		   text: '''Demo-Core'' requires ''Demo-Model'', which the baseline does not declare')
		  location: BslSourceLocation instanceInBaselineMethod;
		  addProfile: BslProfile current;
		  yourself
]

{ #category : 'instance creation' }
BslFinding class >> warningKind: aSymbol subject: aString text: aText [
	"A problem that does not stop a load today but is likely to"

	^ self new
		  setSeverity: #warning
		  kind: aSymbol
		  subject: aString
		  text: aText;
		  yourself
]

{ #category : 'accessing' }
BslFinding >> addFix: aTransformation [

	fixes add: aTransformation
]

{ #category : 'accessing' }
BslFinding >> addProfile: aProfile [

	(profiles includes: aProfile) ifFalse: [ profiles add: aProfile ]
]

{ #category : 'accessing' }
BslFinding >> defaultExplanation [

	^ String streamContents: [ :stream |
			  stream
				  nextPutAll: text;
				  cr;
				  cr;
				  nextPutAll: 'Kind: ';
				  nextPutAll: kind;
				  nextPutAll: ' (';
				  nextPutAll: severity;
				  nextPutAll: ')'.
			  subject ifNotNil: [
					  stream
						  cr;
						  nextPutAll: 'About: ';
						  nextPutAll: subject ].
			  profiles ifNotEmpty: [
					  stream
						  cr;
						  nextPutAll: 'Found under: '.
					  profiles do: [ :each | stream print: each ] separatedBy: [ stream nextPutAll: ', ' ] ].
			  fixes ifNotEmpty: [
					  stream
						  cr;
						  nextPutAll: 'Fixes: see the menu of this finding.' ] ]
]

{ #category : 'accessing' }
BslFinding >> explanation [
	"A longer text for people: what I mean, why it happens and what to do. When no check gave one, my text with where and under which profiles I was found"

	^ explanation ifNil: [ self defaultExplanation ]
]

{ #category : 'accessing' }
BslFinding >> explanation: aString [

	explanation := aString
]

{ #category : 'accessing' }
BslFinding >> fixes [
	"The transformations that would solve me"

	^ fixes
]

{ #category : 'testing' }
BslFinding >> isError [

	^ severity = #error
]

{ #category : 'testing' }
BslFinding >> isInfo [

	^ severity = #info
]

{ #category : 'testing' }
BslFinding >> isSameProblemAs: aFinding [
	"Whether aFinding reports the same thing at the same place, maybe under other profiles"

	^ kind = aFinding kind and: [ subject = aFinding subject and: [ text = aFinding text and: [ location = aFinding location ] ] ]
]

{ #category : 'testing' }
BslFinding >> isWarning [

	^ severity = #warning
]

{ #category : 'accessing' }
BslFinding >> kind [
	"A symbol naming what was found (#undeclaredName, #requirementCycle...), for code and tests"

	^ kind
]

{ #category : 'accessing' }
BslFinding >> location [
	"Where in the baseline source, or nil when no declaration can be pointed at"

	^ location
]

{ #category : 'accessing' }
BslFinding >> location: aSourceLocation [

	location := aSourceLocation
]

{ #category : 'printing' }
BslFinding >> printOn: aStream [

	aStream
		nextPutAll: severity;
		nextPutAll: ' (';
		nextPutAll: kind;
		nextPutAll: ') ';
		nextPutAll: text
]

{ #category : 'accessing' }
BslFinding >> profiles [
	"The profiles under which I was found"

	^ profiles
]

{ #category : 'initialization' }
BslFinding >> setSeverity: aSeverity kind: aSymbol subject: aString text: aText [

	severity := aSeverity.
	kind := aSymbol.
	subject := aString.
	text := aText.
	profiles := OrderedCollection new.
	fixes := OrderedCollection new
]

{ #category : 'accessing' }
BslFinding >> severity [
	"#error, #warning or #info"

	^ severity
]

{ #category : 'accessing' }
BslFinding >> subject [
	"The name of the package, group or project I am about, or of the baseline class"

	^ subject
]

{ #category : 'accessing' }
BslFinding >> text [
	"What was found, for people"

	^ text
]

{ #category : 'accessing' }
BslFinding >> wrongKey [
	"What identifies me when marked as wrong (BslWrongFindings): the same problem found again has the same key"

	^ {
		  kind.
		  subject.
		  text }
]
