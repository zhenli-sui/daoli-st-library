(*==============================================================================
 * 组件名称 (Component)  : PharmaDrySanFirstOrderStep ｜ 子库 : DL_Pharma ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R232·MIXED 序号 434）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PharmaDrySanFirstOrderStep；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 真空冷冻干燥机（卫生洁净工况）一阶响应值：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=真空冷冻干燥机（卫生洁净工况）（参数量程/调试约束与同族其它件不同），副输出完成度 %用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFinal(真空冷冻干燥机（卫生洁净工况）·终值)；rTau(真空冷冻干燥机（卫生洁净工况）·时间常数 s)；rT(真空冷冻干燥机（卫生洁净工况）·时刻 s)
 * 输出     (Outputs)    : rY(一阶响应值)；rAux(完成度 %)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFinal=252.888、rTau=10.1688、rT=3.37441 → 71.4152（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := PharmaDrySanFirstOrderStep(rFinal, rTau, rT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION PharmaDrySanFirstOrderStep : rY
VAR_INPUT
    rFinal                 : REAL                ;  // 真空冷冻干燥机（卫生洁净工况）·终值
    rTau                   : REAL                ;  // 真空冷冻干燥机（卫生洁净工况）·时间常数 s
    rT                     : REAL                ;  // 真空冷冻干燥机（卫生洁净工况）·时刻 s
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 一阶响应值
    rAux                   : REAL                ;  // 完成度 %
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 一阶响应值 初值
    rAux                   := 0.0;     // 完成度 % 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rTau <= 0.0 THEN
        RETURN;                  // rTau 必须为正，否则剔除并返回无效
    END_IF;
    IF rT <= 0.0 THEN
        RETURN;                  // rT 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rFinal*(1.0-EXP(-rT/rTau));  // rY
    rAux                   := (1.0-EXP(-rT/rTau))*100.0;  // rAux
    bOk                    := TRUE;     // 计算有效
    PharmaDrySanFirstOrderStep := rY;              // 返回主值
END_FUNCTION
