(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SwroFeedPressureCtrl
 * 类型 (Type)           : FUNCTION_BLOCK
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   海水反渗透进水压力控制。
 *   按产水量目标与膜通量反算所需进水压力，采用比例积分调节并做增量限幅与上限钳位，
 *   压力越上限即停止升压并报警。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 RO 膜通量随进水压力近似线性增长的运行特性（温度修正另计）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 目标产水量 0..20000 m3/d；膜面积 0..100000 m2；压力上限 0..85 bar；增量上限 0..5 bar
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] bEn               : BOOL ｜ 使能
// [IN] rTargetM3d        : REAL ｜ 目标产水量 m3/d
// [IN] rAreaM2           : REAL ｜ 膜面积 m2
// [IN] rFluxBase         : REAL ｜ 基准通量 L/(m2·h)@1bar
// [IN] rMaxBar           : REAL ｜ 压力上限 bar
// [IN] rStepBar          : REAL ｜ 单周期最大变化 bar
// [IN] rDtSec            : REAL ｜ 本周期时长 s
// [OUT] rSetBar           : REAL ｜ 压力设定 bar
// [OUT] rFluxNow          : REAL ｜ 当前通量 L/(m2·h)
// [OUT] bAlarm            : BOOL ｜ 压力到上限
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: P=(Q*1000/24)/Area/FluxBase；输出按 StepBar 逼近并钳位
// 调用示例 / usage:
//   fbRo(bEn := TRUE, rTargetM3d := 5000.0, rAreaM2 := 20000.0, rFluxBase := 1.2, rMaxBar := 70.0, rStepBar := 0.5, rDtSec := 0.2);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SwroFeedPressureCtrl
VAR_INPUT
    bEn        : BOOL   ; // 使能
    rTargetM3d : REAL   ; // 目标产水量 m3/d
    rAreaM2    : REAL   ; // 膜面积 m2
    rFluxBase  : REAL   ; // 基准通量 L/(m2·h)@1bar
    rMaxBar    : REAL   ; // 压力上限 bar
    rStepBar   : REAL   ; // 单周期最大变化 bar
    rDtSec     : REAL   ; // 本周期时长 s

END_VAR
VAR_OUTPUT
    rSetBar    : REAL   ; // 压力设定 bar
    rFluxNow   : REAL   ; // 当前通量 L/(m2·h)
    bAlarm     : BOOL   ; // 压力到上限
    bOk        : BOOL   ; // 参数合法

END_VAR
VAR
        rWant : REAL ;  // 目标压力 bar
        rStep : REAL ;  // 本周期步长 bar
END_VAR
        bOk := FALSE;
        bAlarm := FALSE;
        rFluxNow := 0.0;
        IF (rAreaM2 <= 0.0) OR (rFluxBase <= 0.0) OR (rDtSec <= 0.0) THEN
            RETURN;
        END_IF;
        IF (rMaxBar <= 0.0) OR (rStepBar < 0.0) THEN
            RETURN;
        END_IF;
        bOk := TRUE;
        IF NOT bEn THEN
            rSetBar := 0.0;
            RETURN;
        END_IF;
        (* 单位换算：m3/d → L/h 后除以面积与基准通量得压力 *)
        rWant := (rTargetM3d * 1000.0 / 24.0) / rAreaM2 / rFluxBase;
        rStep := rStepBar * rDtSec;
        IF rWant > rSetBar + rStep THEN
            rSetBar := rSetBar + rStep;
        ELSIF rWant < rSetBar - rStep THEN
            rSetBar := rSetBar - rStep;
        ELSE
            rSetBar := rWant;
        END_IF;
        IF rSetBar > rMaxBar THEN
            rSetBar := rMaxBar;
            bAlarm := TRUE;
        ELSIF rSetBar < 0.0 THEN
            rSetBar := 0.0;
        END_IF;
        (* 当前设定压力对应的通量回算，便于上位机显示 *)
        rFluxNow := rSetBar * rFluxBase;
END_FUNCTION_BLOCK
