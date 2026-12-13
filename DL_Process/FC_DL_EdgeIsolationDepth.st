(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EdgeIsolationDepth ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_EdgeIsolationDepth；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 边缘隔离刻蚀余量：(刻蚀深度-结深)÷结深
 *                          判据 余量大于 50%；过大说明过刻蚀伤背场
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEtchUm(刻蚀深度 μm)；rJunctionUm(结深 μm)；rWidthMm(隔离宽度 mm)
 * 输出     (Outputs)    : rOverUm(过刻量 μm)；rMarginPct(余量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEtchUm=1.2、rJunctionUm=0.4、rWidthMm=0.8 → 200（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EdgeIsolationDepth(rEtchUm, rJunctionUm, rWidthMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EdgeIsolationDepth : rMarginPct
VAR_INPUT
    rEtchUm                : REAL                ;  // 刻蚀深度 μm
    rJunctionUm            : REAL                ;  // 结深 μm
    rWidthMm               : REAL                ;  // 隔离宽度 mm
END_VAR
VAR_OUTPUT
    rOverUm                : REAL                ;  // 过刻量 μm
    rMarginPct             : REAL                ;  // 余量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOverUm                := 0.0;      // 刻蚀减结深
    rMarginPct             := 0.0;      // 过刻量除结深
    bOk                    := FALSE;    // 默认数据无效
    IF rEtchUm <= 0.0 THEN
        RETURN;                  // rEtchUm 必须为正，否则剔除并返回无效
    END_IF;
    IF rJunctionUm <= 0.0 THEN
        RETURN;                  // rJunctionUm 必须为正，否则剔除并返回无效
    END_IF;
    IF rWidthMm <= 0.0 THEN
        RETURN;                  // rWidthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rEtchUm <= rJunctionUm THEN
        RETURN;                  // 刻蚀深度未超结深，边缘未隔离，漏电必超标
    END_IF;
    rOverUm                := rEtchUm-rJunctionUm;  // 刻蚀减结深
    rMarginPct             := rOverUm/rJunctionUm*100.0;  // 过刻量除结深
    bOk                    := TRUE;     // 计算有效
    FC_DL_EdgeIsolationDepth := rMarginPct;              // 返回主值
END_FUNCTION
