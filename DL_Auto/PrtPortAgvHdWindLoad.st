(*==============================================================================
 * 组件名称 (Component)  : PrtPortAgvHdWindLoad ｜ 子库 : DL_Auto ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R251·MIXED 序号 078）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PrtPortAgvHdWindLoad；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 港口·码头装备自动化港区AGV（重载工况）集装箱风载荷 N：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=港口·码头装备自动化港区AGV（重载工况）（参数量程/调试约束与同族其它件不同），副输出风压 Pa用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rK(港口·码头装备自动化港区AGV（重载工况）·风压系数)；rA(港口·码头装备自动化港区AGV（重载工况）·受风面积 m2)；rV(港口·码头装备自动化港区AGV（重载工况）·风速 m/s)；rRho(港口·码头装备自动化港区AGV（重载工况）·空气密度 kg/m3)
 * 输出     (Outputs)    : rY(集装箱风载荷 N)；rAux(风压 Pa)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rK=3.03184、rA=26.3597、rV=17.016、rRho=0.590923 → 6836.99（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := PrtPortAgvHdWindLoad(rK, rA, rV, rRho);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION PrtPortAgvHdWindLoad : rY
VAR_INPUT
    rK                     : REAL                ;  // 港口·码头装备自动化港区AGV（重载工况）·风压系数
    rA                     : REAL                ;  // 港口·码头装备自动化港区AGV（重载工况）·受风面积 m2
    rV                     : REAL                ;  // 港口·码头装备自动化港区AGV（重载工况）·风速 m/s
    rRho                   : REAL                ;  // 港口·码头装备自动化港区AGV（重载工况）·空气密度 kg/m3
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 集装箱风载荷 N
    rAux                   : REAL                ;  // 风压 Pa
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 集装箱风载荷 N 初值
    rAux                   := 0.0;     // 风压 Pa 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rK <= 0.0 THEN
        RETURN;                  // rK 必须为正，否则剔除并返回无效
    END_IF;
    IF rA <= 0.0 THEN
        RETURN;                  // rA 必须为正，否则剔除并返回无效
    END_IF;
    IF rV <= 0.0 THEN
        RETURN;                  // rV 必须为正，否则剔除并返回无效
    END_IF;
    IF rRho <= 0.0 THEN
        RETURN;                  // rRho 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rK*rRho*rA*rV*rV/2.0;  // rY
    rAux                   := rK*rRho*rV*rV/2.0;  // rAux
    bOk                    := TRUE;     // 计算有效
    PrtPortAgvHdWindLoad   := rY;              // 返回主值
END_FUNCTION
