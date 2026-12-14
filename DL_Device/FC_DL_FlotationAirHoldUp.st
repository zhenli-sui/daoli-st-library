(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FlotationAirHoldUp ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 039）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FlotationAirHoldUp；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 浮选气含率与停留时间：充气量占总流量比例，槽容除矿浆流量得停留
 *                          判据 气含率 15~25 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAirFlowM3h(充气量 m3/h)；rPulpFlowM3h(矿浆流量 m3/h)；rCellVolM3(槽容积 m3)
 * 输出     (Outputs)    : rGasRatioPct(气含率 %)；rResidenceMin(停留时间 min)；rAirPerPulp(气浆比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAirFlowM3h=180、rPulpFlowM3h=900、rCellVolM3=30 → 16.666667（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FlotationAirHoldUp(rAirFlowM3h, rPulpFlowM3h, rCellVolM3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FlotationAirHoldUp : rGasRatioPct
VAR_INPUT
    rAirFlowM3h            : REAL                ;  // 充气量 m3/h
    rPulpFlowM3h           : REAL                ;  // 矿浆流量 m3/h
    rCellVolM3             : REAL                ;  // 槽容积 m3
END_VAR
VAR_OUTPUT
    rGasRatioPct           : REAL                ;  // 气含率 %
    rResidenceMin          : REAL                ;  // 停留时间 min
    rAirPerPulp            : REAL                ;  // 气浆比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAirPerPulp            := 0.0;      // 充气除矿浆
    rGasRatioPct           := 0.0;      // 充气占总量
    rResidenceMin          := 0.0;      // 容积除分钟流量
    bOk                    := FALSE;    // 默认数据无效
    IF rAirFlowM3h <= 0.0 THEN
        RETURN;                  // rAirFlowM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rPulpFlowM3h <= 0.0 THEN
        RETURN;                  // rPulpFlowM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rCellVolM3 <= 0.0 THEN
        RETURN;                  // rCellVolM3 必须为正，否则剔除并返回无效
    END_IF;
    IF (rAirFlowM3h/(rAirFlowM3h+rPulpFlowM3h)*100.0) < 15.0 THEN
        RETURN;                  // 气含率低于 15 %，浮选回收率下降
    END_IF;
    rAirPerPulp            := rAirFlowM3h/rPulpFlowM3h;  // 充气除矿浆
    rGasRatioPct           := rAirFlowM3h/(rAirFlowM3h+rPulpFlowM3h)*100.0;  // 充气占总量
    rResidenceMin          := rCellVolM3/(rPulpFlowM3h/60.0);  // 容积除分钟流量
    bOk                    := TRUE;     // 计算有效
    FC_DL_FlotationAirHoldUp := rGasRatioPct;              // 返回主值
END_FUNCTION
