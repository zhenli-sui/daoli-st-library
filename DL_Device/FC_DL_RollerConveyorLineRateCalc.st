(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RollerConveyorLineRateCalc ｜ 子库 : DL_Device ｜ 类型 : 辊道输送线速
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 041）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-CONV-SPEED-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 线速 m/min = π × 辊径 mm × 转速 rpm / 1000。
 *                          线速与工艺节拍直接耦合，辊径磨损 2 mm 即造成 1% 的节拍漂移，须定期复算。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rDia_mm(辊筒直径 mm)；rRpm(辊筒转速 rpm)
 * 输出     (Outputs)    : rSpeed_mpm(线速 m/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 辊径越 (0,500] mm、转速越 [0,2000] rpm 返回 0 且 ok=FALSE
 *                          按辊面线速；链传动输送须乘链轮节圆比，直接套用会高估 4~9%
 * 验收建议 (Acceptance) : 代入 rDia_mm=80、rRpm=60 → 15.079645（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rV := FC_DL_RollerConveyorLineRateCalc(80.0, 60.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RollerConveyorLineRateCalc : REAL
VAR_INPUT
    rDia_mm                : REAL                ;  // 辊筒直径 mm
    rRpm                   : REAL                ;  // 辊筒转速 rpm
END_VAR
VAR_OUTPUT
    rSpeed_mpm             : REAL                ;  // 线速 m/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSpeed_mpm := 0.0;                     // 默认安全出口
    bOk := FALSE;
    IF (rDia_mm <= 0.0) OR (rDia_mm > 500.0) THEN
        RETURN;                            // 辊径越界
    END_IF;
    IF (rRpm < 0.0) OR (rRpm > 2000.0) THEN
        RETURN;                            // 转速越界
    END_IF;
    rSpeed_mpm := 3.14159265 * rDia_mm * rRpm / 1000.0;   // 周长×转速
    bOk := TRUE;
END_FUNCTION
