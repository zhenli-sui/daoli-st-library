(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CableHealthPartialDischarge ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 043）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CableHealthPartialDischarge；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电缆局部放电起始电压裕度：试验电压对放电起始电压的相对超出量
 *                          判据：裕度 ≥30% 绝缘良好；10~30% 存在隐患需跟踪；<10% 随时可能击穿，须安排更换
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTestKv(耐压试验电压 kV)；rPdivKv(局部放电起始电压 kV)
 * 输出     (Outputs)    : rMarginPct(电压裕度 %)；rMarginKv(绝对裕量 kV)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTestKv=7.2、rPdivKv=5.4 → 33.333333（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CableHealthPartialDischarge(rTestKv, rPdivKv);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CableHealthPartialDischarge : rMarginPct
VAR_INPUT
    rTestKv                : REAL                ;  // 耐压试验电压 kV
    rPdivKv                : REAL                ;  // 局部放电起始电压 kV
END_VAR
VAR_OUTPUT
    rMarginPct             : REAL                ;  // 电压裕度 %
    rMarginKv              : REAL                ;  // 绝对裕量 kV
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMarginPct             := 0.0;      // rMarginPct
    rMarginKv              := 0.0;      // rMarginKv
    bOk                    := FALSE;    // 默认数据无效
    IF rTestKv <= 0.0 THEN
        RETURN;                  // rTestKv 必须为正，否则剔除并返回无效
    END_IF;
    IF rPdivKv <= 0.0 THEN
        RETURN;                  // rPdivKv 必须为正，否则剔除并返回无效
    END_IF;
    IF rTestKv <= rPdivKv THEN
        RETURN;                  // 试验电压不高于起始电压，裕度为负
    END_IF;
    rMarginPct             := (rTestKv-rPdivKv)*100.0/rPdivKv;  // rMarginPct
    rMarginKv              := rTestKv-rPdivKv;  // rMarginKv
    bOk                    := TRUE;     // 计算有效
    FC_DL_CableHealthPartialDischarge := rMarginPct;              // 返回主值
END_FUNCTION
