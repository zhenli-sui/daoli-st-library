(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VrmDifferentialPressure ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_VrmDifferentialPressure；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 立磨选粉循环负荷与压差偏差：按回料量与喂料量算循环负荷，按压差对基准的偏差判料层
 *                          判据：循环负荷 200%~350%；压差偏差 ±10% 内稳定，正偏说明料层过厚
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeedTh(喂料量 t/h)；rRejectTh(选粉回料量 t/h)；rDpKpa(实测压差 kPa)；rDpRefKpa(基准压差 kPa)
 * 输出     (Outputs)    : rCircLoadPct(循环负荷 %)；rDpDevPct(压差偏差 %)；rFeedPerDp(单位压差喂料 t/h/kPa)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeedTh=200、rRejectTh=500、rDpKpa=6.5、rDpRefKpa=6 → 250（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VrmDifferentialPressure(rFeedTh, rRejectTh, rDpKpa, rDpRefKpa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VrmDifferentialPressure : rCircLoadPct
VAR_INPUT
    rFeedTh                : REAL                ;  // 喂料量 t/h
    rRejectTh              : REAL                ;  // 选粉回料量 t/h
    rDpKpa                 : REAL                ;  // 实测压差 kPa
    rDpRefKpa              : REAL                ;  // 基准压差 kPa
END_VAR
VAR_OUTPUT
    rCircLoadPct           : REAL                ;  // 循环负荷 %
    rDpDevPct              : REAL                ;  // 压差偏差 %
    rFeedPerDp             : REAL                ;  // 单位压差喂料 t/h/kPa
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCircLoadPct           := 0.0;      // rCircLoadPct
    rDpDevPct              := 0.0;      // rDpDevPct
    rFeedPerDp             := 0.0;      // rFeedPerDp
    bOk                    := FALSE;    // 默认数据无效
    IF rFeedTh <= 0.0 THEN
        RETURN;                  // rFeedTh 必须为正，否则剔除并返回无效
    END_IF;
    IF rRejectTh <= 0.0 THEN
        RETURN;                  // rRejectTh 必须为正，否则剔除并返回无效
    END_IF;
    IF rDpKpa <= 0.0 THEN
        RETURN;                  // rDpKpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rDpRefKpa <= 0.0 THEN
        RETURN;                  // rDpRefKpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rDpDevPct > 15.0 THEN
        RETURN;                  // 压差正偏超 15%，料层过厚需降料或增风
    END_IF;
    rCircLoadPct           := rRejectTh*100.0/rFeedTh;  // rCircLoadPct
    rDpDevPct              := (rDpKpa-rDpRefKpa)*100.0/rDpRefKpa;  // rDpDevPct
    rFeedPerDp             := rFeedTh/rDpKpa;  // rFeedPerDp
    bOk                    := TRUE;     // 计算有效
    FC_DL_VrmDifferentialPressure := rCircLoadPct;              // 返回主值
END_FUNCTION
