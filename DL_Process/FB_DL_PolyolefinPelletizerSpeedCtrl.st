(*==============================================================================
 * 组件名称 (Component)  : FB_DL_PolyolefinPelletizerSpeedCtrl
 * 类型 (Type)           : FUNCTION_BLOCK
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   聚烯烃造粒机转速控制。
 *   按目标产量与单粒质量反算切粒转速，并对转速输出做增量限幅与上下限钳位，
 *   防止挤出量波动引起转速突跳。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据造粒机产量 Q = n·m·60（n 转速 r/min，m 单粒质量 kg）的关系
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 目标产量 0..20000 kg/h；单粒质量 0.01..1 g；转速上限 0..3000 r/min；单周期变化率 0..200 r/min
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] bEn               : BOOL ｜ 使能
// [IN] rTargetKgph       : REAL ｜ 目标产量 kg/h
// [IN] rPelletG          : REAL ｜ 单粒质量 g
// [IN] rMaxRpm           : REAL ｜ 转速上限 r/min
// [IN] rRateRpm          : REAL ｜ 单周期最大变化 r/min
// [IN] rDtSec            : REAL ｜ 本周期时长 s
// [OUT] rSetRpm           : REAL ｜ 转速设定 r/min
// [OUT] bLimit            : BOOL ｜ 输出已钳位
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: n=Q*1000/(m*60)；输出按 RateRpm 增量逼近并钳位到 MaxRpm
// 调用示例 / usage:
//   fbPel(bEn := TRUE, rTargetKgph := 8000.0, rPelletG := 0.03, rMaxRpm := 1200.0, rRateRpm := 20.0, rDtSec := 0.1);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_PolyolefinPelletizerSpeedCtrl
VAR_INPUT
    bEn         : BOOL   ; // 使能
    rTargetKgph : REAL   ; // 目标产量 kg/h
    rPelletG    : REAL   ; // 单粒质量 g
    rMaxRpm     : REAL   ; // 转速上限 r/min
    rRateRpm    : REAL   ; // 单周期最大变化 r/min
    rDtSec      : REAL   ; // 本周期时长 s

END_VAR
VAR_OUTPUT
    rSetRpm     : REAL   ; // 转速设定 r/min
    bLimit      : BOOL   ; // 输出已钳位
    bOk         : BOOL   ; // 参数合法

END_VAR
VAR
        rWant : REAL ;  // 目标转速 r/min
        rStep : REAL ;  // 本周期允许步长
END_VAR
        bOk := FALSE;
        bLimit := FALSE;
        (* 单粒质量为零或周期异常时保持原设定不动 *)
        IF (rPelletG <= 0.0) OR (rDtSec <= 0.0) THEN
            RETURN;
        END_IF;
        IF (rMaxRpm <= 0.0) OR (rRateRpm < 0.0) THEN
            RETURN;
        END_IF;
        bOk := TRUE;
        IF NOT bEn THEN
            rSetRpm := 0.0;
            RETURN;
        END_IF;
        (* 目标转速：每小时粒数 = 产量(g/h)/单粒(g)，再折 r/min *)
        rWant := rTargetKgph * 1000.0 / rPelletG / 60.0;
        (* 增量限幅：按周期时长折算步长，避免突跳 *)
        rStep := rRateRpm * rDtSec;
        IF rWant > rSetRpm + rStep THEN
            rSetRpm := rSetRpm + rStep;
        ELSIF rWant < rSetRpm - rStep THEN
            rSetRpm := rSetRpm - rStep;
        ELSE
            rSetRpm := rWant;
        END_IF;
        (* 上限钳位并给出限幅标志 *)
        IF rSetRpm > rMaxRpm THEN
            rSetRpm := rMaxRpm;
            bLimit := TRUE;
        ELSIF rSetRpm < 0.0 THEN
            rSetRpm := 0.0;
            bLimit := TRUE;
        END_IF;
END_FUNCTION_BLOCK
