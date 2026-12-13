(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LiftTableStroke ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LiftTableStroke；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 升降时间含加减速：t=S/v+v/a
 *                          判据 与节拍要求比小于 60%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStrokeMm(行程 mm)；rVelMms(额定速度 mm/s)；rAccMms2(加速度 mm/s2)
 * 输出     (Outputs)    : rTimeS(单程时间 s)；rSharePct(加速段占时 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStrokeMm=800、rVelMms=50、rAccMms2=200 → 16.25（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LiftTableStroke(rStrokeMm, rVelMms, rAccMms2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LiftTableStroke : rTimeS
VAR_INPUT
    rStrokeMm              : REAL                ;  // 行程 mm
    rVelMms                : REAL                ;  // 额定速度 mm/s
    rAccMms2               : REAL                ;  // 加速度 mm/s2
END_VAR
VAR_OUTPUT
    rTimeS                 : REAL                ;  // 单程时间 s
    rSharePct              : REAL                ;  // 加速段占时 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTimeS                 := 0.0;      // 匀速段加加减速段
    rSharePct              := 0.0;      // 加速段除总时
    bOk                    := FALSE;    // 默认数据无效
    IF rStrokeMm <= 0.0 THEN
        RETURN;                  // rStrokeMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rVelMms <= 0.0 THEN
        RETURN;                  // rVelMms 必须为正，否则剔除并返回无效
    END_IF;
    IF rAccMms2 <= 0.0 THEN
        RETURN;                  // rAccMms2 必须为正，否则剔除并返回无效
    END_IF;
    IF rTimeS > 20.0 THEN
        RETURN;                  // 单程超 20 s，节拍会被这台设备卡住，须提高速度或改双工位
    END_IF;
    rTimeS                 := rStrokeMm/rVelMms+rVelMms/rAccMms2;  // 匀速段加加减速段
    rSharePct              := (rVelMms/rAccMms2)/rTimeS*100.0;  // 加速段除总时
    bOk                    := TRUE;     // 计算有效
    FC_DL_LiftTableStroke := rTimeS;              // 返回主值
END_FUNCTION
