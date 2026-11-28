"
I am the baseline of the Baseliner, a tool to read, validate and edit Metacello baselines.

The packages depend only on what a Pharo image already has (Metacello-Core, Metacello-MVS), so I declare no other project.

Groups: `Core` (the model), `Tests`, and `default` (both).
"
Class {
	#name : 'BaselineOfNewToolsBaseliner',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfNewToolsBaseliner',
	#package : 'BaselineOfNewToolsBaseliner'
}

{ #category : 'baselines' }
BaselineOfNewToolsBaseliner >> baseline: spec [

	<baseline>
	spec for: #common do: [
		spec
			package: 'NewTools-Baseliner-Core';
			package: 'NewTools-Baseliner-Core-Tests' with: [ spec requires: #( 'NewTools-Baseliner-Core' ) ];
			package: 'NewTools-Baseliner-Transformations' with: [ spec requires: #( 'NewTools-Baseliner-Core' ) ];
			package: 'NewTools-Baseliner-Transformations-Tests' with: [
				spec requires:
					#( 'NewTools-Baseliner-Core' 'NewTools-Baseliner-Transformations' 'NewTools-Baseliner-Validation'
					   'NewTools-Baseliner-Core-Tests' ) ];
			package: 'NewTools-Baseliner-Validation'
			with: [ spec requires: #( 'NewTools-Baseliner-Core' 'NewTools-Baseliner-Transformations' ) ];
			package: 'NewTools-Baseliner-Validation-Tests'
			with: [ spec requires: #( 'NewTools-Baseliner-Core' 'NewTools-Baseliner-Validation' 'NewTools-Baseliner-Core-Tests' ) ];
			package: 'NewTools-Baseliner-Release'
			with: [ spec requires: #( 'NewTools-Baseliner-Core' 'NewTools-Baseliner-Validation' ) ];
			package: 'NewTools-Baseliner-Release-Tests'
			with: [ spec requires: #( 'NewTools-Baseliner-Core' 'NewTools-Baseliner-Release' ) ];
			package: 'NewTools-Baseliner-UI' with: [
				spec requires:
					#( 'NewTools-Baseliner-Core' 'NewTools-Baseliner-Transformations' 'NewTools-Baseliner-Validation'
					   'NewTools-Baseliner-Release' ) ];
			package: 'NewTools-Baseliner-UI-Tests' with: [
				spec requires:
					#( 'NewTools-Baseliner-Core' 'NewTools-Baseliner-UI' 'NewTools-Baseliner-Core-Tests' 'NewTools-Baseliner-Transformations'
					   'NewTools-Baseliner-Release' ) ].
		spec
			group: 'Core' with: #( 'NewTools-Baseliner-Core' 'NewTools-Baseliner-Transformations' 'NewTools-Baseliner-Validation'
				   'NewTools-Baseliner-Release' );
			group: 'UI' with: #( 'NewTools-Baseliner-UI' );
			group: 'Tests'
			with: #( 'NewTools-Baseliner-Core-Tests' 'NewTools-Baseliner-Transformations-Tests' 'NewTools-Baseliner-Validation-Tests'
				   'NewTools-Baseliner-UI-Tests' 'NewTools-Baseliner-Release-Tests' );
			group: 'default' with: #( 'Core' 'UI' 'Tests' ) ]
]
