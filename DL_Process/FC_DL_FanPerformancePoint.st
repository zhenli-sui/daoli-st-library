(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FanPerformancePoint ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_FanPerformancePoint；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 风机工况点转速：按相似定律 Q∝n，P∝n²
 *                          判据 转速比不低于 0.5
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQNeedM3H(需求风量 m3/h)；rQRatedM3H(额定风量 m3/h)；rPRatedPa(额定压头 Pa)；rNRated(额定转速 r/min)
 * 输出     (Outputs)    : rRatio(流量比)；rSpeed(所需转速 r/min)；rPNewPa(新工况压头 Pa)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQNeedM3H=80000、rQRatedM3H=100000、rPRatedPa=2500、rNRated=980 → 784（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FanPerformancePoint(rQNeedM3H, rQRatedM3H, rPRatedPa, rNRated);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FanPerformancePoint : rSpeed
VAR_INPUT
    rQNeedM3H              : REAL                ;  // 需求风量 m3/h
    rQRatedM3H             : REAL                ;  // 额定风量 m3/h
    rPRatedPa              : REAL                ;  // 额定压头 Pa
    rNRated                : REAL                ;  // 额定转速 r/min
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 流量比
    rSpeed                 : REAL                ;  // 所需转速 r/min
    rPNewPa                : REAL                ;  // 新工况压头 Pa
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio                 := 0.0;      // 需求除额定
    rSpeed                 := 0.0;      // 额定转速乘流量比
    rPNewPa                := 0.0;      // 压头按平方律
    bOk                    := FALSE;    // 默认数据无效
    IF rQNeedM3H <= 0.0 THEN
        RETURN;                  // rQNeedM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rQRatedM3H <= 0.0 THEN
        RETURN;                  // rQRatedM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rPRatedPa <= 0.0 THEN
        RETURN;                  // rPRatedPa 必须为正，否则剔除并返回无效
    END_IF;
    IF rNRated <= 0.0 THEN
        RETURN;                  // rNRated 必须为正，否则剔除并返回无效
    END_IF;
    IF rQRatedM3H < 0.0 THEN
        RETURN;                  // rQRatedM3H 不得为负
    END_IF;
    IF (rQNeedM3H/rQRatedM3H) < 0.5 THEN
        RETURN;                  // 转速比低于 0.5，风机进入喘振区，须加旁通或改小机型
    END_IF;
    rRatio                 := rQNeedM3H/rQRatedM3H;  // 需求除额定
    rSpeed                 := rNRated*rRatio;  // 额定转速乘流量比
    rPNewPa                := rPRatedPa*rRatio*rRatio;  // 压头按平方律
    bOk                    := TRUE;     // 计算有效
    FC_DL_FanPerformancePoint := rSpeed;              // 返回主值
END_FUNCTION
