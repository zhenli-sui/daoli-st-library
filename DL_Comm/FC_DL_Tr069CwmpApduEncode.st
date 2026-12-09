(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Tr069CwmpApduEncode
 * 类型 (Type)           : FUNCTION : BOOL
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   TR-069 CWMP SOAP 信封 APDU 编码。
 *   由 RPC 方法名与参数对数拼出 SOAP 信封骨架，
 *   并按参数个数预留闭合标签，防止报文结构不完整。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 TR-069 CWMP SOAP 信封结构与 RPC 方法节点约定
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 方法名 1..32 字符；参数对数 0..16
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] sMethod           : STRING ｜ RPC 方法名
// [IN] iParamPairs       : DINT ｜ 参数对个数
// [OUT] sApdu             : STRING ｜ SOAP 信封 APDU
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: <soap:Envelope>…<cwmp:Method><ParameterList>n×<ParameterValueStruct>…</ParameterList></cwmp:Method>…
// 调用示例 / usage:
//   bOk := FC_DL_Tr069CwmpApduEncode('GetParameterValues', 2, sApdu);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Tr069CwmpApduEncode : BOOL
VAR_INPUT
    sMethod     : STRING ; // RPC 方法名
    iParamPairs : DINT   ; // 参数对个数

END_VAR
VAR_OUTPUT
    sApdu       : STRING ; // SOAP 信封 APDU
    bOk         : BOOL   ; // 参数合法

END_VAR
VAR
        i : DINT ;  // 参数循环下标
END_VAR
        sApdu := '';
        bOk := FALSE;
        IF LEN(sMethod) = 0 THEN
            RETURN;
        END_IF;
        IF (LEN(sMethod) > 32) OR (iParamPairs < 0) OR (iParamPairs > 16) THEN
            RETURN;
        END_IF;
        sApdu := '<soap:Envelope><soap:Body><cwmp:';
        sApdu := CONCAT(sApdu, sMethod);
        sApdu := CONCAT(sApdu, '><ParameterList>');
        (* 参数结构体按对数重复展开，保证闭合标签成对 *)
        FOR i := 1 TO iParamPairs DO
            sApdu := CONCAT(sApdu, '<ParameterValueStruct></ParameterValueStruct>');
        END_FOR;
        sApdu := CONCAT(sApdu, '</ParameterList></cwmp:');
        sApdu := CONCAT(sApdu, sMethod);
        sApdu := CONCAT(sApdu, '></soap:Body></soap:Envelope>');
        bOk := TRUE;
        FC_DL_Tr069CwmpApduEncode := TRUE;
END_FUNCTION
