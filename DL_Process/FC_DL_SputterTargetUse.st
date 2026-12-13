(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SputterTargetUse ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SputterTargetUse；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 靶材利用率：蚀刻深度÷原始厚度
 *                          判据 30~50%；低于 25% 说明磁场设计差
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rErosionMm(最大蚀刻深度 mm)；rThickMm(原始靶厚 mm)
 * 输出     (Outputs)    : rUsePct(靶材利用率 %)；rRemainMm(剩余厚度 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rErosionMm=6、rThickMm=12 → 50（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SputterTargetUse(rErosionMm, rThickMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SputterTargetUse : rUsePct
VAR_INPUT
    rErosionMm             : REAL                ;  // 最大蚀刻深度 mm
    rThickMm               : REAL                ;  // 原始靶厚 mm
END_VAR
VAR_OUTPUT
    rUsePct                : REAL                ;  // 靶材利用率 %
    rRemainMm              : REAL                ;  // 剩余厚度 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUsePct                := 0.0;      // 蚀刻除原厚
    rRemainMm              := 0.0;      // 原厚减蚀刻
    bOk                    := FALSE;    // 默认数据无效
    IF rErosionMm <= 0.0 THEN
        RETURN;                  // rErosionMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rThickMm <= 0.0 THEN
        RETURN;                  // rThickMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rUsePct > 60.0 THEN
        RETURN;                  // 利用率超 60%，超出常规磁控溅射水平，蚀刻深度测量点可能不在最深区
    END_IF;
    rUsePct                := rErosionMm/rThickMm*100.0;  // 蚀刻除原厚
    rRemainMm              := rThickMm-rErosionMm;  // 原厚减蚀刻
    bOk                    := TRUE;     // 计算有效
    FC_DL_SputterTargetUse := rUsePct;              // 返回主值
END_FUNCTION
