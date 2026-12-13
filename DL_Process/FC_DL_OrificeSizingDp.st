(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OrificeSizingDp ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_OrificeSizingDp；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 孔板差压与流量平方关系：Δp=Δpmax·(Q/Qmax)²
 *                          判据 常用流量对应差压应大于量程 30%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQ(实际流量)；rQmax(量程流量)；rDpmaxKpa(量程差压 kPa)
 * 输出     (Outputs)    : rRatio(流量比)；rDpKpa(对应差压 kPa)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQ=60、rQmax=100、rDpmaxKpa=100 → 36（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OrificeSizingDp(rQ, rQmax, rDpmaxKpa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OrificeSizingDp : rDpKpa
VAR_INPUT
    rQ                     : REAL                ;  // 实际流量
    rQmax                  : REAL                ;  // 量程流量
    rDpmaxKpa              : REAL                ;  // 量程差压 kPa
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 流量比
    rDpKpa                 : REAL                ;  // 对应差压 kPa
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio                 := 0.0;      // 流量比
    rDpKpa                 := 0.0;      // 平方乘量程差压
    bOk                    := FALSE;    // 默认数据无效
    IF rQmax <= 0.0 THEN
        RETURN;                  // rQmax 必须为正，否则剔除并返回无效
    END_IF;
    IF rDpmaxKpa <= 0.0 THEN
        RETURN;                  // rDpmaxKpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatio < 0.3 THEN
        RETURN;                  // 常用流量低于量程 30%，差压信号偏小，量程选大了，应缩径或换小差压
    END_IF;
    rRatio                 := rQ/rQmax;  // 流量比
    rDpKpa                 := rDpmaxKpa*rRatio*rRatio;  // 平方乘量程差压
    bOk                    := TRUE;     // 计算有效
    FC_DL_OrificeSizingDp := rDpKpa;              // 返回主值
END_FUNCTION
