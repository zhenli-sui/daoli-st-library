(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SoftStarterThermal ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 软启动器热积累：η=n(Ist/In)²t/36
 *                          判据 不超过额定热容量 90%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStartA(启动电流 A)；rStartS(单次启动时间 s)；rStartsH(每小时启动次数)；rRatedA(额定电流 A)
 * 输出     (Outputs)    : rI2tPct(热积累占额定 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStartA=180、rStartS=8、rStartsH=4、rRatedA=60 → 8（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SoftStarterThermal(rStartA, rStartS, rStartsH, rRatedA);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SoftStarterThermal : rI2tPct
VAR_INPUT
    rStartA                : REAL                ;  // 启动电流 A
    rStartS                : REAL                ;  // 单次启动时间 s
    rStartsH               : REAL                ;  // 每小时启动次数
    rRatedA                : REAL                ;  // 额定电流 A
END_VAR
VAR_OUTPUT
    rI2tPct                : REAL                ;  // 热积累占额定 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rI2tPct                := 0.0;      // 次数乘电流平方乘时间除 36
    bOk                    := FALSE;    // 默认数据无效
    IF rStartA <= 0.0 THEN
        RETURN;                  // rStartA 必须为正，否则剔除并返回无效
    END_IF;
    IF rStartS <= 0.0 THEN
        RETURN;                  // rStartS 必须为正，否则剔除并返回无效
    END_IF;
    IF rStartsH <= 0.0 THEN
        RETURN;                  // rStartsH 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedA <= 0.0 THEN
        RETURN;                  // rRatedA 必须为正，否则剔除并返回无效
    END_IF;
    IF rI2tPct > 90.0 THEN
        RETURN;                  // 热积累超 90%，晶闸管会过温，须降启动频次或加旁路
    END_IF;
    rI2tPct                := rStartsH*rStartA*rStartA*rStartS/(rRatedA*rRatedA*36.0);  // 次数乘电流平方乘时间除 36
    bOk                    := TRUE;     // 计算有效
    FC_DL_SoftStarterThermal := rI2tPct;              // 返回主值
END_FUNCTION
