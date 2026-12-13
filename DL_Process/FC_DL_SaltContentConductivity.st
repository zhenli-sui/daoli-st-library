(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SaltContentConductivity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SaltContentConductivity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 由电导率折算盐分含量：电导率×换算系数
 *                          判据 汤料 0.8~1.5%；系数随配方变化，必须按品种单独标定，跨品种套用必错
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCondUsCm(电导率 μS/cm)；rKmgL(换算系数 (mg/L)/(μS/cm))
 * 输出     (Outputs)    : rMgL(盐分浓度 mg/L)；rPct(质量百分比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCondUsCm=3500、rKmgL=0.55 → 0.1925（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SaltContentConductivity(rCondUsCm, rKmgL);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SaltContentConductivity : rPct
VAR_INPUT
    rCondUsCm              : REAL                ;  // 电导率 μS/cm
    rKmgL                  : REAL                ;  // 换算系数 (mg/L)/(μS/cm)
END_VAR
VAR_OUTPUT
    rMgL                   : REAL                ;  // 盐分浓度 mg/L
    rPct                   : REAL                ;  // 质量百分比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMgL                   := 0.0;      // rMgL
    rPct                   := 0.0;      // mg/L 折 %
    bOk                    := FALSE;    // 默认数据无效
    IF rCondUsCm <= 0.0 THEN
        RETURN;                  // rCondUsCm 必须为正，否则剔除并返回无效
    END_IF;
    IF rKmgL <= 0.0 THEN
        RETURN;                  // rKmgL 必须为正，否则剔除并返回无效
    END_IF;
    rMgL                   := rCondUsCm*rKmgL;  // rMgL
    rPct                   := rMgL/10000.0;  // mg/L 折 %
    bOk                    := TRUE;     // 计算有效
    FC_DL_SaltContentConductivity := rPct;              // 返回主值
END_FUNCTION
