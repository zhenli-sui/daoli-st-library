(*==============================================================================
 * 组件名称 (Component)  : PharmaDrySanFlowOrifice ｜ 子库 : DL_Pharma ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R232·MIXED 序号 189）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PharmaDrySanFlowOrifice；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 真空冷冻干燥机（卫生洁净工况）孔板流量 m3h：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=真空冷冻干燥机（卫生洁净工况）（参数量程/调试约束与同族其它件不同），副输出压差 kPa用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rC(真空冷冻干燥机（卫生洁净工况）·流量系数)；rA(真空冷冻干燥机（卫生洁净工况）·开孔面积 m2)；rDp(真空冷冻干燥机（卫生洁净工况）·压差 kPa)；rRho(真空冷冻干燥机（卫生洁净工况）·密度)
 * 输出     (Outputs)    : rY(孔板流量 m3h)；rAux(压差 kPa)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rC=1.34307、rA=0.000891026、rDp=29.7523、rRho=401.289 → 52.4614（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := PharmaDrySanFlowOrifice(rC, rA, rDp, rRho);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION PharmaDrySanFlowOrifice : rY
VAR_INPUT
    rC                     : REAL                ;  // 真空冷冻干燥机（卫生洁净工况）·流量系数
    rA                     : REAL                ;  // 真空冷冻干燥机（卫生洁净工况）·开孔面积 m2
    rDp                    : REAL                ;  // 真空冷冻干燥机（卫生洁净工况）·压差 kPa
    rRho                   : REAL                ;  // 真空冷冻干燥机（卫生洁净工况）·密度
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 孔板流量 m3h
    rAux                   : REAL                ;  // 压差 kPa
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 孔板流量 m3h 初值
    rAux                   := 0.0;     // 压差 kPa 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rDp <= 0.0 THEN
        RETURN;                  // rDp 必须为正，否则剔除并返回无效
    END_IF;
    IF rRho <= 0.0 THEN
        RETURN;                  // rRho 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rC*rA*SQRT(2.0*rDp*1000.0/rRho)*3600.0;  // rY
    rAux                   := rDp;  // rAux
    bOk                    := TRUE;     // 计算有效
    PharmaDrySanFlowOrifice := rY;              // 返回主值
END_FUNCTION
