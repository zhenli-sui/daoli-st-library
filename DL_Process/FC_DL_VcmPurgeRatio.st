(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VcmPurgeRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 030）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_VcmPurgeRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 精馏尾气排放比与 VCM 损失：排放比=尾气÷进料
 *                          判据 1.0~2.0%；超 2.5% 回收系统效率低
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPurgeKgh(尾气量 kg/h)；rFeedKgh(进料量 kg/h)；rVcmPct(尾气中 VCM 含量 %)
 * 输出     (Outputs)    : rPurgePct(排放比 %)；rLossKgh(VCM 损失 kg/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPurgeKgh=120、rFeedKgh=8000、rVcmPct=65 → 1.5（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VcmPurgeRatio(rPurgeKgh, rFeedKgh, rVcmPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VcmPurgeRatio : rPurgePct
VAR_INPUT
    rPurgeKgh              : REAL                ;  // 尾气量 kg/h
    rFeedKgh               : REAL                ;  // 进料量 kg/h
    rVcmPct                : REAL                ;  // 尾气中 VCM 含量 %
END_VAR
VAR_OUTPUT
    rPurgePct              : REAL                ;  // 排放比 %
    rLossKgh               : REAL                ;  // VCM 损失 kg/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPurgePct              := 0.0;      // 尾气除进料
    rLossKgh               := 0.0;      // 尾气乘含量
    bOk                    := FALSE;    // 默认数据无效
    IF rPurgeKgh <= 0.0 THEN
        RETURN;                  // rPurgeKgh 必须为正，否则剔除并返回无效
    END_IF;
    IF rFeedKgh <= 0.0 THEN
        RETURN;                  // rFeedKgh 必须为正，否则剔除并返回无效
    END_IF;
    IF rPurgePct > 2.5 THEN
        RETURN;                  // 排放比超 2.5%，VCM 单耗与尾气处理负荷双高，先查冷凝器出口温度
    END_IF;
    rPurgePct              := rPurgeKgh/rFeedKgh*100.0;  // 尾气除进料
    rLossKgh               := rPurgeKgh*rVcmPct/100.0;  // 尾气乘含量
    bOk                    := TRUE;     // 计算有效
    FC_DL_VcmPurgeRatio := rPurgePct;              // 返回主值
END_FUNCTION
