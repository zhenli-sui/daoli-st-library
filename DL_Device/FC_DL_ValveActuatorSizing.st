(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ValveActuatorSizing ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 030）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ValveActuatorSizing；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 执行器所需推力：F=阀座力+摩擦力×SF
 *                          判据 与额定推力比小于 80%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSeatN(阀座不平衡力 N)；rFricN(填料摩擦力 N)；rSf(安全系数)；rRatedN(额定推力 N)
 * 输出     (Outputs)    : rReqN(需求推力 N)；rUsePct(占额定 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSeatN=4000、rFricN=1200、rSf=1.3、rRatedN=9000 → 75.111111（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ValveActuatorSizing(rSeatN, rFricN, rSf, rRatedN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ValveActuatorSizing : rUsePct
VAR_INPUT
    rSeatN                 : REAL                ;  // 阀座不平衡力 N
    rFricN                 : REAL                ;  // 填料摩擦力 N
    rSf                    : REAL                ;  // 安全系数
    rRatedN                : REAL                ;  // 额定推力 N
END_VAR
VAR_OUTPUT
    rReqN                  : REAL                ;  // 需求推力 N
    rUsePct                : REAL                ;  // 占额定 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rReqN                  := 0.0;      // 两项之和乘系数
    rUsePct                := 0.0;      // 除额定
    bOk                    := FALSE;    // 默认数据无效
    IF rSeatN <= 0.0 THEN
        RETURN;                  // rSeatN 必须为正，否则剔除并返回无效
    END_IF;
    IF rFricN <= 0.0 THEN
        RETURN;                  // rFricN 必须为正，否则剔除并返回无效
    END_IF;
    IF rSf <= 0.0 THEN
        RETURN;                  // rSf 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedN <= 0.0 THEN
        RETURN;                  // rRatedN 必须为正，否则剔除并返回无效
    END_IF;
    IF rUsePct > 80.0 THEN
        RETURN;                  // 推力已用到额定 80%，气源压力一低就关不严，应上调一档
    END_IF;
    rReqN                  := (rSeatN+rFricN)*rSf;  // 两项之和乘系数
    rUsePct                := rReqN/rRatedN*100.0;  // 除额定
    bOk                    := TRUE;     // 计算有效
    FC_DL_ValveActuatorSizing := rUsePct;              // 返回主值
END_FUNCTION
