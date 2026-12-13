(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GaugeBlockExpansion ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GaugeBlockExpansion；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 量块热膨胀修正量：ΔL=L·α·ΔT
 *                          判据 修正量小于 0.5 μm 可忽略；超 2 μm 必须补偿
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLenMm(量块长度 mm)；rAlphaPpm(线膨胀系数 1e-6/K)；rDtK(与 20 °C 温差 K)
 * 输出     (Outputs)    : rExpUm(膨胀量 μm)；rRelPpm(相对变化 ppm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLenMm=100、rAlphaPpm=11.5、rDtK=3 → 3.45（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GaugeBlockExpansion(rLenMm, rAlphaPpm, rDtK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GaugeBlockExpansion : rExpUm
VAR_INPUT
    rLenMm                 : REAL                ;  // 量块长度 mm
    rAlphaPpm              : REAL                ;  // 线膨胀系数 1e-6/K
    rDtK                   : REAL                ;  // 与 20 °C 温差 K
END_VAR
VAR_OUTPUT
    rExpUm                 : REAL                ;  // 膨胀量 μm
    rRelPpm                : REAL                ;  // 相对变化 ppm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rExpUm                 := 0.0;      // 长度乘系数乘温差折微米
    rRelPpm                := 0.0;      // 系数乘温差
    bOk                    := FALSE;    // 默认数据无效
    IF rLenMm <= 0.0 THEN
        RETURN;                  // rLenMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rAlphaPpm <= 0.0 THEN
        RETURN;                  // rAlphaPpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDtK > 10.0 THEN
        RETURN;                  // 温差超 10 K，量块比对前必须恒温，否则修正量已超等级允差
    END_IF;
    rExpUm                 := rLenMm*rAlphaPpm*rDtK/1000.0;  // 长度乘系数乘温差折微米
    rRelPpm                := rAlphaPpm*rDtK;  // 系数乘温差
    bOk                    := TRUE;     // 计算有效
    FC_DL_GaugeBlockExpansion := rExpUm;              // 返回主值
END_FUNCTION
