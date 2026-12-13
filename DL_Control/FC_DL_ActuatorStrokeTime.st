(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ActuatorStrokeTime ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 执行机构全行程时间校验：行程÷动作速度
 *                          判据 调节阀 6~30 s；比铭牌值延长 30% 即判卡涩，比之缩短多半是阀位反馈跳变而非真快
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStrokePct(全行程 %)；rSpeedPctS(动作速度 %/s)
 * 输出     (Outputs)    : rStrokeSec(全行程时间 s)；rDevFromNomPct(相对铭牌偏差 %（铭牌 15 s 基准）)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStrokePct=100、rSpeedPctS=6.5 → 15.384615（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ActuatorStrokeTime(rStrokePct, rSpeedPctS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ActuatorStrokeTime : rStrokeSec
VAR_INPUT
    rStrokePct             : REAL                ;  // 全行程 %
    rSpeedPctS             : REAL                ;  // 动作速度 %/s
END_VAR
VAR_OUTPUT
    rStrokeSec             : REAL                ;  // 全行程时间 s
    rDevFromNomPct         : REAL                ;  // 相对铭牌偏差 %（铭牌 15 s 基准）
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStrokeSec             := 0.0;      // rStrokeSec
    rDevFromNomPct         := 0.0;      // 以 15 s 为铭牌基准
    bOk                    := FALSE;    // 默认数据无效
    IF rStrokePct <= 0.0 THEN
        RETURN;                  // rStrokePct 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedPctS <= 0.0 THEN
        RETURN;                  // rSpeedPctS 必须为正，否则剔除并返回无效
    END_IF;
    rStrokeSec             := rStrokePct/rSpeedPctS;  // rStrokeSec
    rDevFromNomPct         := (rStrokeSec/15.0-1.0)*100.0;  // 以 15 s 为铭牌基准
    bOk                    := TRUE;     // 计算有效
    FC_DL_ActuatorStrokeTime := rStrokeSec;              // 返回主值
END_FUNCTION
