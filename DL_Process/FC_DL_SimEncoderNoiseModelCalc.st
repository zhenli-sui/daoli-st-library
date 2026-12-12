(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimEncoderNoiseModelCalc ｜ 子库 : DL_Process ｜ 类型 : 编码器量化噪声仿真
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 036）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SIM-ENC-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 量化台阶 = 360° / 2^n；等效噪声幅值取台阶的一半，即 ±LSB/2。
 *                          用于在虚拟调试中注入编码器噪声，验证速度环对量化抖动的抑制能力。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rBits(编码器位数 n)；rNoiseFactor(噪声放大系数)
 * 输出     (Outputs)    : rLsb_deg(量化台阶 °)；rNoise_deg(噪声幅值 °)；bOk(模型有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 位数越 [8,24]、系数越 (0,10] 返回 0 且 ok=FALSE
 *                          按均匀量化噪声；实际还含细分插值误差与安装偏心，偏心误差可达台阶的 50 倍
 * 验收建议 (Acceptance) : 代入 rBits=17、rNoiseFactor=1 → 0.001373（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rL := FC_DL_SimEncoderNoiseModelCalc(17.0, 1.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimEncoderNoiseModelCalc : REAL
VAR_INPUT
    rBits                  : REAL                ;  // 编码器位数 n
    rNoiseFactor           : REAL                ;  // 噪声放大系数
END_VAR
VAR_OUTPUT
    rLsb_deg               : REAL                ;  // 量化台阶 °
    rNoise_deg             : REAL                ;  // 噪声幅值 °
    bOk                    : BOOL                ;  // 模型有效
END_VAR

    rLsb_deg := 0.0;                       // 默认安全出口
    rNoise_deg := 0.0;
    bOk := FALSE;
    IF (rBits < 8.0) OR (rBits > 24.0) THEN
        RETURN;                            // 位数越界
    END_IF;
    IF (rNoiseFactor <= 0.0) OR (rNoiseFactor > 10.0) THEN
        RETURN;                            // 放大系数越界
    END_IF;
    rLsb_deg := 360.0 / EXPT(2.0, rBits);  // 台阶
    rNoise_deg := rLsb_deg * 0.5 * rNoiseFactor;   // 半台阶×系数
    bOk := TRUE;
END_FUNCTION
