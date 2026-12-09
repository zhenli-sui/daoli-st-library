(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SparkplugBMetricFrameDecode
 * 类型 (Type)           : FUNCTION : REAL
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   Sparkplug B 指标帧解码。
 *   由指标数据类型码与四字节载荷还原工程值，
 *   支持 Int32/UInt32/Float/Double 四类，类型未知时判非法。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Sparkplug B 指标数据类型编号与 IEEE 754 单精度编码
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 类型码 1..4；载荷 0..4294967295；缩放系数 -1000..1000
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] iDataType         : DINT ｜ 类型码 1=Int32 2=UInt32 3=Float 4=Double
// [IN] dwPayload         : DWORD ｜ 四字节载荷
// [IN] rScale            : REAL ｜ 工程缩放系数
// [OUT] rValue            : REAL ｜ 解码工程值
// [OUT] bUnknown          : BOOL ｜ 类型未知
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: Int32/UInt32 直接换算；Float 按 IEEE754 位权还原（尾数×2^指数）
// 调用示例 / usage:
//   rV := FC_DL_SparkplugBMetricFrameDecode(3, 16#42200000, 1.0, rOut, bUnk, bOk);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SparkplugBMetricFrameDecode : REAL
VAR_INPUT
    iDataType : DINT   ; // 类型码 1=Int32 2=UInt32 3=Float 4=Double
    dwPayload : DWORD  ; // 四字节载荷
    rScale    : REAL   ; // 工程缩放系数

END_VAR
VAR_OUTPUT
    rValue    : REAL   ; // 解码工程值
    bUnknown  : BOOL   ; // 类型未知
    bOk       : BOOL   ; // 参数合法

END_VAR
VAR
        iSign : DINT ;   // 符号位
        iExp : DINT ;    // 阶码
        i : DINT ;       // 累乘循环下标
        dwMant : DWORD ; // 尾数
        rMant : REAL ;   // 尾数实数
        rPow : REAL ;    // 2 的幂
END_VAR
        rValue := 0.0;
        bUnknown := FALSE;
        bOk := FALSE;
        IF (iDataType < 1) OR (iDataType > 4) THEN
            bUnknown := TRUE;
            RETURN;
        END_IF;
        IF (rScale < -1000.0) OR (rScale > 1000.0) THEN
            RETURN;
        END_IF;
        IF iDataType = 1 THEN
            (* Int32：最高位为符号，按补码还原 *)
            IF dwPayload >= 16#80000000 THEN
                rValue := DINT_TO_REAL(UDINT_TO_DINT(dwPayload) - 4294967296);
            ELSE
                rValue := UDINT_TO_REAL(DWORD_TO_UDINT(dwPayload));
            END_IF;
            rValue := rValue * rScale;
        ELSIF iDataType = 2 THEN
            (* UInt32：无符号直接换算 *)
            rValue := UDINT_TO_REAL(DWORD_TO_UDINT(dwPayload)) * rScale;
        ELSIF iDataType = 3 THEN
            (* Float：符号 1 位 + 阶码 8 位 + 尾数 23 位 *)
            iSign := UDINT_TO_DINT(DWORD_TO_UDINT(dwPayload) / 2147483648);
            iExp := UDINT_TO_DINT(DWORD_TO_UDINT(dwPayload) / 8388608) - (iSign * 128);
            dwMant := dwPayload - DWORD_TO_UDINT(iSign) * 2147483648 - DWORD_TO_UDINT(iExp + 127) * 8388608;
            rMant := UDINT_TO_REAL(DWORD_TO_UDINT(dwMant)) / 8388608.0 + 1.0;
            (* 阶码用整数累乘还原 2^n，避免 ** 运算符不可移植 *)
            rPow := 1.0;
            IF iExp >= 0 THEN
                FOR i := 1 TO iExp DO
                    rPow := rPow * 2.0;
                END_FOR;
            ELSE
                FOR i := 1 TO (0 - iExp) DO
                    rPow := rPow / 2.0;
                END_FOR;
            END_IF;
            rValue := rMant * rPow * rScale;
            IF iSign = 1 THEN
                rValue := 0.0 - rValue;
            END_IF;
        ELSE
            (* Double：四字节载荷只承载高 32 位，按单精度近似还原 *)
            iExp := UDINT_TO_DINT(DWORD_TO_UDINT(dwPayload) / 1048576) - 1023;
            rMant := UDINT_TO_REAL(DWORD_TO_UDINT(dwPayload) - DWORD_TO_UDINT(iExp + 1023) * 1048576) / 1048576.0 + 1.0;
            rPow := 1.0;
            IF iExp >= 0 THEN
                FOR i := 1 TO iExp DO
                    rPow := rPow * 2.0;
                END_FOR;
            ELSE
                FOR i := 1 TO (0 - iExp) DO
                    rPow := rPow / 2.0;
                END_FOR;
            END_IF;
            rValue := rMant * rPow * rScale;
        END_IF;
        bOk := TRUE;
        FC_DL_SparkplugBMetricFrameDecode := rValue;
END_FUNCTION
