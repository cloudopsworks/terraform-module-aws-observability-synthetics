const assert = require('node:assert/strict');
const { EventEmitter } = require('node:events');
const { Module } = require('node:module');
const { test } = require('node:test');

test('both Node canary handlers send the Synthetics User-Agent', async (t) => {
    const runtimeUserAgent = 'CloudWatchSynthetics/canary-test';
    let userAgentAvailable = true;
    const request = { url: 'https://example.test/health', retry: { count: 1 } };
    const config = {
        requests: [
            request,
            { ...request, headers: { 'uSeR-aGeNt': 'HealthProbe/2.0', Accept: 'application/json' } },
            { ...request, headers: { 'User-Agent': 'AWS Synthetics Canary' } }
        ]
    };
    const originalConfig = structuredClone(config);
    const sentHeaders = { ordinary: [], traced: [] };
    const dependencies = {
        '@aws-sdk/client-ssm': {
            SSMClient: class {
                async send() {
                    return { Parameter: { Value: JSON.stringify(config) } };
                }
            },
            GetParameterCommand: class {}
        },
        'js-yaml': { load: () => config },
        Synthetics: {
            getCanaryUserAgentString() {
                if (!userAgentAvailable) {
                    throw new Error('Synthetics user agent unavailable');
                }
                return runtimeUserAgent;
            },
            async executeHttpStep(_step, options, validateResponse) {
                sentHeaders.traced.push(options.headers);
                await validateResponse({ statusCode: 200 });
            }
        },
        SyntheticsLogger: { info() {}, warn() {}, error() {} },
        https: {
            request(options, onResponse) {
                sentHeaders.ordinary.push(options.headers);
                const outgoingRequest = new EventEmitter();
                outgoingRequest.end = () => {
                    const response = Object.assign(new EventEmitter(), { statusCode: 200, headers: {} });
                    onResponse(response);
                    response.emit('end');
                };
                return outgoingRequest;
            }
        }
    };

    const requireModule = Module.prototype.require;
    const requireMock = t.mock.method(Module.prototype, 'require', function (name) {
        return Object.hasOwn(dependencies, name) ? dependencies[name] : requireModule.call(this, name);
    });
    const handlers = [
        require('../sources/standard/nodejs/node_modules/canary_handler').handler,
        require('../sources/standard/nodejs/node_modules/trace_canary_handler').handler
    ];
    requireMock.mock.restore();

    const previousParameterName = process.env.CONFIG_SSM_PARAMETER_NAME;
    process.env.CONFIG_SSM_PARAMETER_NAME = 'canary-test-config';
    t.after(() => {
        if (previousParameterName === undefined) {
            delete process.env.CONFIG_SSM_PARAMETER_NAME;
        } else {
            process.env.CONFIG_SSM_PARAMETER_NAME = previousParameterName;
        }
    });

    for (const canaryAgent of [runtimeUserAgent, 'AWS-Synthetics/1.0 (Node.js)']) {
        sentHeaders.ordinary.length = 0;
        sentHeaders.traced.length = 0;
        const expectedHeaders = [
            { 'User-Agent': canaryAgent },
            { 'User-Agent': `${canaryAgent} HealthProbe/2.0`, Accept: 'application/json' },
            { 'User-Agent': canaryAgent }
        ];

        for (const handler of handlers) {
            assert.equal((await handler()).success, true);
        }
        assert.deepEqual(sentHeaders.ordinary, expectedHeaders, 'ordinary HTTP request headers');
        assert.deepEqual(sentHeaders.traced, expectedHeaders, 'traced HTTP request headers');
        assert.deepEqual(config, originalConfig, 'loaded request configuration');
        userAgentAvailable = false;
    }
});
