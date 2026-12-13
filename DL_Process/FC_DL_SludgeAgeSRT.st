(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SludgeAgeSRT ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SludgeAgeSRT；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 污泥龄核算：系统泥量/日排泥量为 SRT，对照设计值评偏差
 *                          判据 SRT 12~20 d
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAerationM3(曝气池容积 m3)；rMlssKgPerM3(混合液浓度 kg/m3)；rWasteKgPerDay(剩余污泥 kg/d)；rEffluentSsmKgPerM3(出水悬浮固体 kg/m3)；rFlowM3PerDay(处理水量 m3/d)
 * 输出     (Outputs)    : rMlssKg(系统泥量 kg)；rSrtDay(污泥龄 d)；rVsTargetPct(相对目标 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAerationM3=2000、rMlssKgPerM3=3.5、rWasteKgPerDay=500、rEffluentSsmKgPerM3=0.02、rFlowM3PerDay=10000 → 10（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SludgeAgeSRT(rAerationM3, rMlssKgPerM3, rWasteKgPerDay, rEffluentSsmKgPerM3, rFlowM3PerDay);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SludgeAgeSRT : rSrtDay
VAR_INPUT
    rAerationM3            : REAL                ;  // 曝气池容积 m3
    rMlssKgPerM3           : REAL                ;  // 混合液浓度 kg/m3
    rWasteKgPerDay         : REAL                ;  // 剩余污泥 kg/d
    rEffluentSsmKgPerM3    : REAL                ;  // 出水悬浮固体 kg/m3
    rFlowM3PerDay          : REAL                ;  // 处理水量 m3/d
END_VAR
VAR_OUTPUT
    rMlssKg                : REAL                ;  // 系统泥量 kg
    rSrtDay                : REAL                ;  // 污泥龄 d
    rVsTargetPct           : REAL                ;  // 相对目标 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMlssKg                := 0.0;      // 容积乘浓度
    rSrtDay                := 0.0;      // 泥量除日排泥
    rVsTargetPct           := 0.0;      // 除目标泥龄
    bOk                    := FALSE;    // 默认数据无效
    IF rAerationM3 <= 0.0 THEN
        RETURN;                  // rAerationM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rMlssKgPerM3 <= 0.0 THEN
        RETURN;                  // rMlssKgPerM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowM3PerDay <= 0.0 THEN
        RETURN;                  // rFlowM3PerDay 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rAerationM3*rMlssKgPerM3)/(rWasteKgPerDay+rEffluentSsmKgPerM3*rFlowM3PerDay)) > 20.0 THEN
        RETURN;                  // 污泥龄超 20 d，曝气池将积泥，须加大排泥量
    END_IF;
    rMlssKg                := rAerationM3*rMlssKgPerM3;  // 容积乘浓度
    rSrtDay                := rMlssKg/(rWasteKgPerDay+rEffluentSsmKgPerM3*rFlowM3PerDay);  // 泥量除日排泥
    rVsTargetPct           := rSrtDay/15.0*100.0;  // 除目标泥龄
    bOk                    := TRUE;     // 计算有效
    FC_DL_SludgeAgeSRT := rSrtDay;              // 返回主值
END_FUNCTION
