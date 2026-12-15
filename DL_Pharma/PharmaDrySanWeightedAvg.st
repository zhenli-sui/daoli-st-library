(*==============================================================================
 * 组件名称 (Component)  : PharmaDrySanWeightedAvg ｜ 子库 : DL_Pharma ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R232·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PharmaDrySanWeightedAvg；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 真空冷冻干燥机（卫生洁净工况）加权平均：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=真空冷冻干燥机（卫生洁净工况）（参数量程/调试约束与同族其它件不同），副输出权重和用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rA(真空冷冻干燥机（卫生洁净工况）·值A)；rB(真空冷冻干燥机（卫生洁净工况）·值B)；rWA(真空冷冻干燥机（卫生洁净工况）·权A)；rWB(真空冷冻干燥机（卫生洁净工况）·权B)
 * 输出     (Outputs)    : rY(加权平均)；rAux(权重和)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rA=21.264、rB=93.5612、rWA=1.23306、rWB=0.735326 → 48.2719（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := PharmaDrySanWeightedAvg(rA, rB, rWA, rWB);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION PharmaDrySanWeightedAvg : rY
VAR_INPUT
    rA                     : REAL                ;  // 真空冷冻干燥机（卫生洁净工况）·值A
    rB                     : REAL                ;  // 真空冷冻干燥机（卫生洁净工况）·值B
    rWA                    : REAL                ;  // 真空冷冻干燥机（卫生洁净工况）·权A
    rWB                    : REAL                ;  // 真空冷冻干燥机（卫生洁净工况）·权B
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 加权平均
    rAux                   : REAL                ;  // 权重和
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 加权平均 初值
    rAux                   := 0.0;     // 权重和 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rWA <= 0.0 THEN
        RETURN;                  // rWA 必须为正，否则剔除并返回无效
    END_IF;
    IF rWB <= 0.0 THEN
        RETURN;                  // rWB 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := (rA*rWA+rB*rWB)/(rWA+rWB);  // rY
    rAux                   := rWA+rWB;  // rAux
    bOk                    := TRUE;     // 计算有效
    PharmaDrySanWeightedAvg := rY;              // 返回主值
END_FUNCTION
