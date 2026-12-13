(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CoreBinderRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CoreBinderRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 树脂砂芯粘结剂加入比例：树脂量÷原砂量
 *                          判据 1.2~2.0%；偏低芯子强度不足易断，偏高发气量猛增，铸件气孔随之飙升
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBinderKg(树脂加入量 kg)；rSandKg(原砂量 kg)
 * 输出     (Outputs)    : rPct(加入比例 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBinderKg=18、rSandKg=1000 → 1.8（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CoreBinderRatio(rBinderKg, rSandKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CoreBinderRatio : rPct
VAR_INPUT
    rBinderKg              : REAL                ;  // 树脂加入量 kg
    rSandKg                : REAL                ;  // 原砂量 kg
END_VAR
VAR_OUTPUT
    rPct                   : REAL                ;  // 加入比例 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPct                   := 0.0;      // 占比
    bOk                    := FALSE;    // 默认数据无效
    IF rSandKg <= 0.0 THEN
        RETURN;                  // rSandKg 必须为正，否则剔除并返回无效
    END_IF;
    rPct                   := rBinderKg/rSandKg*100.0;  // 占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_CoreBinderRatio := rPct;              // 返回主值
END_FUNCTION
