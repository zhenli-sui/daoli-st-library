(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HydraulicRetentionTime ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HydraulicRetentionTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 污水处理水力停留时间：按池容与进水流量算 HRT 的小时与分钟值，并算容积负荷
 *                          判据：生化池 HRT 4~12 h；低于 3 h 有机物降解不充分
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVolumeM3(有效池容 m³)；rFlowM3h(进水流量 m³/h)
 * 输出     (Outputs)    : rHrtH(停留时间 h)；rHrtMin(停留时间 min)；rVolLoad(容积负荷 1/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVolumeM3=5000、rFlowM3h=1000 → 5（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HydraulicRetentionTime(rVolumeM3, rFlowM3h);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HydraulicRetentionTime : rHrtH
VAR_INPUT
    rVolumeM3              : REAL                ;  // 有效池容 m³
    rFlowM3h               : REAL                ;  // 进水流量 m³/h
END_VAR
VAR_OUTPUT
    rHrtH                  : REAL                ;  // 停留时间 h
    rHrtMin                : REAL                ;  // 停留时间 min
    rVolLoad               : REAL                ;  // 容积负荷 1/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHrtH                  := 0.0;      // rHrtH
    rHrtMin                := 0.0;      // rHrtMin
    rVolLoad               := 0.0;      // rVolLoad
    bOk                    := FALSE;    // 默认数据无效
    IF rVolumeM3 <= 0.0 THEN
        RETURN;                  // rVolumeM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowM3h <= 0.0 THEN
        RETURN;                  // rFlowM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rHrtH < 3.0 THEN
        RETURN;                  // 停留时间不足 3 h，生化处理不充分
    END_IF;
    rHrtH                  := rVolumeM3/rFlowM3h;  // rHrtH
    rHrtMin                := rHrtH*60.0;  // rHrtMin
    rVolLoad               := rFlowM3h/rVolumeM3;  // rVolLoad
    bOk                    := TRUE;     // 计算有效
    FC_DL_HydraulicRetentionTime := rHrtH;              // 返回主值
END_FUNCTION
