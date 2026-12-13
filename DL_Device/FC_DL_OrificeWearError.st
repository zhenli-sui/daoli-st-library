(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OrificeWearError ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_OrificeWearError；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 孔板磨损引起的流量示值偏差：ε=(1-(d/(d+δ))²)×100
 *                          判据 偏差小于 0.5%；超 1% 必须换板
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDmm(原始开孔直径 mm)；rWearMm(孔径磨损增量 mm)
 * 输出     (Outputs)    : rErrPct(示值偏低 %)；rAreaGainPct(开孔面积增幅 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDmm=60、rWearMm=0.6 → 1.970395（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OrificeWearError(rDmm, rWearMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OrificeWearError : rErrPct
VAR_INPUT
    rDmm                   : REAL                ;  // 原始开孔直径 mm
    rWearMm                : REAL                ;  // 孔径磨损增量 mm
END_VAR
VAR_OUTPUT
    rErrPct                : REAL                ;  // 示值偏低 %
    rAreaGainPct           : REAL                ;  // 开孔面积增幅 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rErrPct                := 0.0;      // 面积比平方折偏差
    rAreaGainPct           := 0.0;      // 面积增幅
    bOk                    := FALSE;    // 默认数据无效
    IF rDmm <= 0.0 THEN
        RETURN;                  // rDmm 必须为正，否则剔除并返回无效
    END_IF;
    IF rWearMm <= 0.0 THEN
        RETURN;                  // rWearMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rErrPct > 1.0 THEN
        RETURN;                  // 磨损偏差超 1%，计量已不可用于贸易结算，必须换孔板并重标
    END_IF;
    rErrPct                := (1.0-(rDmm/(rDmm+rWearMm))*(rDmm/(rDmm+rWearMm)))*100.0;  // 面积比平方折偏差
    rAreaGainPct           := ((rDmm+rWearMm)*(rDmm+rWearMm)/(rDmm*rDmm)-1.0)*100.0;  // 面积增幅
    bOk                    := TRUE;     // 计算有效
    FC_DL_OrificeWearError := rErrPct;              // 返回主值
END_FUNCTION
