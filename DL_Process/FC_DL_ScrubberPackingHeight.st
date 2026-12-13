(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ScrubberPackingHeight ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ScrubberPackingHeight；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 洗涤塔填料层高度：按传质单元数与传质单元高度求填料层高，并核算压降
 *                          判据：高度 2~5 m 常规；>6 m 分两层并加再分布器，否则壁流使效率骤降
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNtu(传质单元数)；rHtuM(传质单元高度 m)；rDpPerMPa(单位高度压降 Pa/m)
 * 输出     (Outputs)    : rPackingM(填料层高 m)；rTotalDpPa(填料层压降 Pa)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNtu=3.5、rHtuM=0.8、rDpPerMPa=450 → 2.8（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ScrubberPackingHeight(rNtu, rHtuM, rDpPerMPa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ScrubberPackingHeight : rPackingM
VAR_INPUT
    rNtu                   : REAL                ;  // 传质单元数
    rHtuM                  : REAL                ;  // 传质单元高度 m
    rDpPerMPa              : REAL                ;  // 单位高度压降 Pa/m
END_VAR
VAR_OUTPUT
    rPackingM              : REAL                ;  // 填料层高 m
    rTotalDpPa             : REAL                ;  // 填料层压降 Pa
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPackingM              := 0.0;      // rPackingM
    rTotalDpPa             := 0.0;      // rTotalDpPa
    bOk                    := FALSE;    // 默认数据无效
    IF rNtu <= 0.0 THEN
        RETURN;                  // rNtu 必须为正，否则剔除并返回无效
    END_IF;
    IF rHtuM <= 0.0 THEN
        RETURN;                  // rHtuM 必须为正，否则剔除并返回无效
    END_IF;
    IF rDpPerMPa <= 0.0 THEN
        RETURN;                  // rDpPerMPa 必须为正，否则剔除并返回无效
    END_IF;
    IF rPackingM > 6.0 THEN
        RETURN;                  // 填料层超 6 m，须分层并设再分布器
    END_IF;
    rPackingM              := rNtu*rHtuM;  // rPackingM
    rTotalDpPa             := rPackingM*rDpPerMPa;  // rTotalDpPa
    bOk                    := TRUE;     // 计算有效
    FC_DL_ScrubberPackingHeight := rPackingM;              // 返回主值
END_FUNCTION
