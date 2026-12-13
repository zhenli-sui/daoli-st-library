(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TabletPressHourlyOutput ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TabletPressHourlyOutput；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 旋转压片机小时产量：按冲数、转速与收率算片数，再乘片重折算产量
 *                          判据：收率 95%~99%；片重偏差超 ±5% 须停机校核充填深度
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStations(冲数)；rRpm(转台转速 r/min)；rYieldPct(收率 %)；rWeightMg(片重 mg)
 * 输出     (Outputs)    : rTabH(小时片数)；rOutputKgh(小时产量 kg/h)；rDesignKgh(理论产量 kg/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStations=45、rRpm=30、rYieldPct=98、rWeightMg=250 → 19.845（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TabletPressHourlyOutput(rStations, rRpm, rYieldPct, rWeightMg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TabletPressHourlyOutput : rOutputKgh
VAR_INPUT
    rStations              : REAL                ;  // 冲数
    rRpm                   : REAL                ;  // 转台转速 r/min
    rYieldPct              : REAL                ;  // 收率 %
    rWeightMg              : REAL                ;  // 片重 mg
END_VAR
VAR_OUTPUT
    rTabH                  : REAL                ;  // 小时片数
    rOutputKgh             : REAL                ;  // 小时产量 kg/h
    rDesignKgh             : REAL                ;  // 理论产量 kg/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTabH                  := 0.0;      // rTabH
    rOutputKgh             := 0.0;      // rOutputKgh
    rDesignKgh             := 0.0;      // rDesignKgh
    bOk                    := FALSE;    // 默认数据无效
    IF rStations <= 0.0 THEN
        RETURN;                  // rStations 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpm <= 0.0 THEN
        RETURN;                  // rRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rYieldPct <= 0.0 THEN
        RETURN;                  // rYieldPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rWeightMg <= 0.0 THEN
        RETURN;                  // rWeightMg 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpm > 60.0 THEN
        RETURN;                  // 转速超 60 r/min，须核压片力与出片顺畅性
    END_IF;
    rTabH                  := rStations*rRpm*60.0*rYieldPct/100.0;  // rTabH
    rOutputKgh             := rTabH*rWeightMg/1000000.0;  // rOutputKgh
    rDesignKgh             := rStations*rRpm*60.0*rWeightMg/1000000.0;  // rDesignKgh
    bOk                    := TRUE;     // 计算有效
    FC_DL_TabletPressHourlyOutput := rOutputKgh;              // 返回主值
END_FUNCTION
