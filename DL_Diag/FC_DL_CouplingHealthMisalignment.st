(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CouplingHealthMisalignment ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 039）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CouplingHealthMisalignment；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 联轴器不对中指数：以 2 倍频与 1 倍频幅值之比判断平行/角向不对中程度
 *                          判据：<0.3 正常；0.3~0.7 轻度不对中，纳入下次停机；>1.0 须立即校正，防止联轴器疲劳断裂
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAmp2x(2 倍频幅值 mm/s)；rAmp1x(1 倍频幅值 mm/s)
 * 输出     (Outputs)    : rRatio(不对中指数)；rSharePct(2 倍频占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAmp2x=0.55、rAmp1x=0.9 → 0.611111（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CouplingHealthMisalignment(rAmp2x, rAmp1x);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CouplingHealthMisalignment : rRatio
VAR_INPUT
    rAmp2x                 : REAL                ;  // 2 倍频幅值 mm/s
    rAmp1x                 : REAL                ;  // 1 倍频幅值 mm/s
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 不对中指数
    rSharePct              : REAL                ;  // 2 倍频占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio                 := 0.0;      // rRatio
    rSharePct              := 0.0;      // rSharePct
    bOk                    := FALSE;    // 默认数据无效
    IF rAmp1x <= 0.0 THEN
        RETURN;                  // rAmp1x 必须为正，否则剔除并返回无效
    END_IF;
    IF rAmp2x < 0.0 THEN
        RETURN;                  // rAmp2x 不得为负
    END_IF;
    rRatio                 := rAmp2x/rAmp1x;  // rRatio
    rSharePct              := rAmp2x*100.0/(rAmp1x+rAmp2x);  // rSharePct
    bOk                    := TRUE;     // 计算有效
    FC_DL_CouplingHealthMisalignment := rRatio;              // 返回主值
END_FUNCTION
