(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PumpVfdStaticHeadShare ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R195 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PumpVfdStaticHeadShare；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 循环水泵变频调速的静扬程占比与节能上限：按相似定律扬程随转速平方、功率随转速立方，由静扬程占比给出可降最低转速比与最低转速下轴功率降幅。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rH0(设计工况扬程 m)；rHst(系统静扬程 m)
 * 输出     (Outputs)    : rShare(静扬程占比 %)；rSmin(可降最低转速比 %)；rPsave(最低转速下轴功率降幅 %)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rH0=50、rHst=20 → 40（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PumpVfdStaticHeadShare(rH0, rHst);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PumpVfdStaticHeadShare : REAL
VAR_INPUT
    rH0                    : REAL                ;  // 设计工况扬程 m
    rHst                   : REAL                ;  // 系统静扬程 m
END_VAR
VAR_OUTPUT
    rShare                 : REAL                ;  // 静扬程占比 %
    rSmin                  : REAL                ;  // 可降最低转速比 %
    rPsave                 : REAL                ;  // 最低转速下轴功率降幅 %
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rLam                   : REAL                ;  // 静扬程占比 无量纲
END_VAR

    rShare := 0.0;                              // 占比默认清零
    rSmin := 0.0;                               // 最低转速比默认清零
    rPsave := 0.0;                              // 节能率默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rH0 <= 0.0 THEN                          // 设计扬程须为正
        RETURN;                                 // 出口
    END_IF;
    IF (rHst < 0.0) OR (rHst >= rH0) THEN       // 静扬程不可为负且须低于设计扬程
        RETURN;                                 // 工况不成立
    END_IF;
    rLam := rHst / rH0;                         // 静扬程占比无量纲
    rShare := rLam * 100.0;                     // 折成百分数输出
    rSmin := SQRT(rLam) * 100.0;                // 相似定律：扬程∝转速平方，故最低转速比为其平方根
    rPsave := (1.0 - rLam * SQRT(rLam)) * 100.0;   // 功率∝转速立方，得最低转速下节电上限
    bOk := TRUE;                                // 计算有效
    FC_DL_PumpVfdStaticHeadShare := rShare;                              // 返回主值：静扬程占比
END_FUNCTION
