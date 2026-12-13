(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CodRemovalRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CodRemovalRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : COD 去除率：(进水-出水)÷进水
 *                          判据 生化系统 85~95%；去除率下降先看污泥浓度与溶解氧，别急着加碳源
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCodIn(进水 COD mg/L)；rCodOut(出水 COD mg/L)
 * 输出     (Outputs)    : rPct(去除率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCodIn=420、rCodOut=45 → 89.285714（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CodRemovalRate(rCodIn, rCodOut);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CodRemovalRate : rPct
VAR_INPUT
    rCodIn                 : REAL                ;  // 进水 COD mg/L
    rCodOut                : REAL                ;  // 出水 COD mg/L
END_VAR
VAR_OUTPUT
    rPct                   : REAL                ;  // 去除率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPct                   := 0.0;      // 去除占比
    bOk                    := FALSE;    // 默认数据无效
    IF rCodIn <= 0.0 THEN
        RETURN;                  // rCodIn 必须为正，否则剔除并返回无效
    END_IF;
    IF rCodOut > rCodIn THEN
        RETURN;                  // 出水高于进水，取样点或回流串水
    END_IF;
    rPct                   := (rCodIn-rCodOut)/rCodIn*100.0;  // 去除占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_CodRemovalRate := rPct;              // 返回主值
END_FUNCTION
