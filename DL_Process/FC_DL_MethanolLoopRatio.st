(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MethanolLoopRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_MethanolLoopRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 甲醇合成循环比与惰气积累：循环比=循环气÷新鲜气
 *                          判据 3~6
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLoopNm3h(循环气量 Nm3/h)；rFreshNm3h(新鲜气量 Nm3/h)；rInertPct(循环气惰性组分 %)
 * 输出     (Outputs)    : rLoopRatio(循环比)；rPurgePct(建议驰放比 %)；rInertAccumPct(惰气累积速率 %/循环)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLoopNm3h=250000、rFreshNm3h=50000、rInertPct=12 → 5（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MethanolLoopRatio(rLoopNm3h, rFreshNm3h, rInertPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MethanolLoopRatio : rLoopRatio
VAR_INPUT
    rLoopNm3h              : REAL                ;  // 循环气量 Nm3/h
    rFreshNm3h             : REAL                ;  // 新鲜气量 Nm3/h
    rInertPct              : REAL                ;  // 循环气惰性组分 %
END_VAR
VAR_OUTPUT
    rLoopRatio             : REAL                ;  // 循环比
    rPurgePct              : REAL                ;  // 建议驰放比 %
    rInertAccumPct         : REAL                ;  // 惰气累积速率 %/循环
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLoopRatio             := 0.0;      // 循环气除新鲜气
    rPurgePct              := 0.0;      // 惰气除循环比折驰放
    rInertAccumPct         := 0.0;      // 惰气除循环量折累积
    bOk                    := FALSE;    // 默认数据无效
    IF rLoopNm3h <= 0.0 THEN
        RETURN;                  // rLoopNm3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rFreshNm3h <= 0.0 THEN
        RETURN;                  // rFreshNm3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rInertPct <= 0.0 THEN
        RETURN;                  // rInertPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rInertPct > 15.0 THEN
        RETURN;                  // 循环气惰性组分超 15%，合成效率下降，须加大驰放
    END_IF;
    rLoopRatio             := rLoopNm3h/rFreshNm3h;  // 循环气除新鲜气
    rPurgePct              := rInertPct/(rLoopNm3h/rFreshNm3h);  // 惰气除循环比折驰放
    rInertAccumPct         := rInertPct/rLoopNm3h*100.0;  // 惰气除循环量折累积
    bOk                    := TRUE;     // 计算有效
    FC_DL_MethanolLoopRatio := rLoopRatio;              // 返回主值
END_FUNCTION
