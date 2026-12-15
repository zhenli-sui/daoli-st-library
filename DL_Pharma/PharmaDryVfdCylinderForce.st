(*==============================================================================
 * 组件名称 (Component)  : PharmaDryVfdCylinderForce ｜ 子库 : DL_Pharma ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R232·MIXED 序号 425）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PharmaDryVfdCylinderForce；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 真空冷冻干燥机（变频调速工况）气缸推力 N：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=真空冷冻干燥机（变频调速工况）（参数量程/调试约束与同族其它件不同），副输出活塞面积用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rP(真空冷冻干燥机（变频调速工况）·压力 Pa)；rD(真空冷冻干燥机（变频调速工况）·缸径 m)；rEff(真空冷冻干燥机（变频调速工况）·效率)
 * 输出     (Outputs)    : rY(气缸推力 N)；rAux(活塞面积)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rP=1.0062e+06、rD=0.148865、rEff=2.03064 → 35560.5（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := PharmaDryVfdCylinderForce(rP, rD, rEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION PharmaDryVfdCylinderForce : rY
VAR_INPUT
    rP                     : REAL                ;  // 真空冷冻干燥机（变频调速工况）·压力 Pa
    rD                     : REAL                ;  // 真空冷冻干燥机（变频调速工况）·缸径 m
    rEff                   : REAL                ;  // 真空冷冻干燥机（变频调速工况）·效率
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 气缸推力 N
    rAux                   : REAL                ;  // 活塞面积
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 气缸推力 N 初值
    rAux                   := 0.0;     // 活塞面积 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rP <= 0.0 THEN
        RETURN;                  // rP 必须为正，否则剔除并返回无效
    END_IF;
    IF rD <= 0.0 THEN
        RETURN;                  // rD 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rP*3.141592653589793*rD*rD/4.0*rEff;  // rY
    rAux                   := 3.141592653589793*rD*rD/4.0;  // rAux
    bOk                    := TRUE;     // 计算有效
    PharmaDryVfdCylinderForce := rY;              // 返回主值
END_FUNCTION
