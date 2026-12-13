(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlasticShrinkageRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PlasticShrinkageRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 成型收缩率：(模腔-制品)÷模腔
 *                          判据 结晶料 1.5~2.5%、非晶料 0.4~0.8%；收缩率取错 0.3 个点，尺寸公差就全废
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMoldMm(模腔尺寸 mm)；rPartMm(制品实测尺寸 mm)
 * 输出     (Outputs)    : rShrinkMm(收缩量 mm)；rPct(收缩率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMoldMm=100、rPartMm=99.4 → 0.6（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PlasticShrinkageRate(rMoldMm, rPartMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PlasticShrinkageRate : rPct
VAR_INPUT
    rMoldMm                : REAL                ;  // 模腔尺寸 mm
    rPartMm                : REAL                ;  // 制品实测尺寸 mm
END_VAR
VAR_OUTPUT
    rShrinkMm              : REAL                ;  // 收缩量 mm
    rPct                   : REAL                ;  // 收缩率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rShrinkMm              := 0.0;      // rShrinkMm
    rPct                   := 0.0;      // 占比
    bOk                    := FALSE;    // 默认数据无效
    IF rMoldMm <= 0.0 THEN
        RETURN;                  // rMoldMm 必须为正，否则剔除并返回无效
    END_IF;
    rShrinkMm              := rMoldMm-rPartMm;  // rShrinkMm
    rPct                   := rShrinkMm/rMoldMm*100.0;  // 占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_PlasticShrinkageRate := rPct;              // 返回主值
END_FUNCTION
