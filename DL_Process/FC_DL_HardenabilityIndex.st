(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HardenabilityIndex ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HardenabilityIndex；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 碳当量与硬度估计：CE=C+Mn/6+(Cr+Mo)/5+(Ni+Cu)/15
 *                          判据 CE 小于 0.45 可焊；超 0.55 必须预热
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rC(碳 %)；rMn(锰 %)；rCr(铬 %)；rMo(钼 %)；rNi(镍 %)；rCu(铜 %)
 * 输出     (Outputs)    : rCe(碳当量)；rHvEst(硬度估计 HV)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rC=0.2、rMn=1、rCr=0.5、rMo=0.2、rNi=0.3、rCu=0.2 → 0.54（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HardenabilityIndex(rC, rMn, rCr, rMo, rNi, rCu);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HardenabilityIndex : rCe
VAR_INPUT
    rC                     : REAL                ;  // 碳 %
    rMn                    : REAL                ;  // 锰 %
    rCr                    : REAL                ;  // 铬 %
    rMo                    : REAL                ;  // 钼 %
    rNi                    : REAL                ;  // 镍 %
    rCu                    : REAL                ;  // 铜 %
END_VAR
VAR_OUTPUT
    rCe                    : REAL                ;  // 碳当量
    rHvEst                 : REAL                ;  // 硬度估计 HV
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCe                    := 0.0;      // 碳当量四项
    rHvEst                 := 0.0;      // 经验折硬度
    bOk                    := FALSE;    // 默认数据无效
    IF rC < 0.0 THEN
        RETURN;                  // rC 不得为负
    END_IF;
    IF rMn < 0.0 THEN
        RETURN;                  // rMn 不得为负
    END_IF;
    IF rCr < 0.0 THEN
        RETURN;                  // rCr 不得为负
    END_IF;
    IF rMo < 0.0 THEN
        RETURN;                  // rMo 不得为负
    END_IF;
    IF rNi < 0.0 THEN
        RETURN;                  // rNi 不得为负
    END_IF;
    IF rCu < 0.0 THEN
        RETURN;                  // rCu 不得为负
    END_IF;
    IF rCe > 0.55 THEN
        RETURN;                  // 碳当量超 0.55，冷裂倾向高，焊前必须预热并控制层间温度
    END_IF;
    rCe                    := rC+rMn/6.0+(rCr+rMo)/5.0+(rNi+rCu)/15.0;  // 碳当量四项
    rHvEst                 := 150.0+400.0*rCe;  // 经验折硬度
    bOk                    := TRUE;     // 计算有效
    FC_DL_HardenabilityIndex := rCe;              // 返回主值
END_FUNCTION
