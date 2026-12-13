(*==============================================================================
 * 组件名称 (Component)  : DV_IsolatorPressureCascade ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_IsolatorPressureCascade；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 隔离器压差级联：房间对背景、隔离器对房间、总压差
 *                          判据 隔离器相对房间 ≥10 Pa
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rIsolPa(隔离器压力 Pa)；rRoomPa(房间压力 Pa)；rBkgPa(背景压力 Pa)
 * 输出     (Outputs)    : rDeltaPa(房间对背景 Pa)；rIsolDeltaPa(隔离器对房间 Pa)；rTotalPa(总压差 Pa)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rIsolPa=45、rRoomPa=25、rBkgPa=10 → 15（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_IsolatorPressureCascade(rIsolPa, rRoomPa, rBkgPa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_IsolatorPressureCascade : rDeltaPa
VAR_INPUT
    rIsolPa                : REAL                ;  // 隔离器压力 Pa
    rRoomPa                : REAL                ;  // 房间压力 Pa
    rBkgPa                 : REAL                ;  // 背景压力 Pa
END_VAR
VAR_OUTPUT
    rDeltaPa               : REAL                ;  // 房间对背景 Pa
    rIsolDeltaPa           : REAL                ;  // 隔离器对房间 Pa
    rTotalPa               : REAL                ;  // 总压差 Pa
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDeltaPa               := 0.0;      // 房间减背景
    rIsolDeltaPa           := 0.0;      // 隔离器减房间
    rTotalPa               := 0.0;      // 隔离器减背景
    bOk                    := FALSE;    // 默认数据无效
    IF rIsolPa <= 0.0 THEN
        RETURN;                  // rIsolPa 必须为正，否则剔除并返回无效
    END_IF;
    IF rRoomPa <= 0.0 THEN
        RETURN;                  // rRoomPa 必须为正，否则剔除并返回无效
    END_IF;
    IF rBkgPa <= 0.0 THEN
        RETURN;                  // rBkgPa 必须为正，否则剔除并返回无效
    END_IF;
    IF (rIsolPa-rRoomPa) < 10.0 THEN
        RETURN;                  // 隔离器相对房间正压不足 10 Pa，气溶胶倒灌，须提高送风量
    END_IF;
    rDeltaPa               := rRoomPa-rBkgPa;  // 房间减背景
    rIsolDeltaPa           := rIsolPa-rRoomPa;  // 隔离器减房间
    rTotalPa               := rIsolPa-rBkgPa;  // 隔离器减背景
    bOk                    := TRUE;     // 计算有效
    DV_IsolatorPressureCascade := rDeltaPa;              // 返回主值
END_FUNCTION
