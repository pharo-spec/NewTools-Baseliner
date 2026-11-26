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
			package: 'NewTools-Baseliner-Core-Tests' with: [ spec requires: #( 'NewTools-Baseliner-Core' ) ].
		spec
			group: 'Core' with: #( 'NewTools-Baseliner-Core' );
			group: 'Tests' with: #( 'NewTools-Baseliner-Core-Tests' );
			group: 'default' with: #( 'Core' 'Tests' ) ]
]
